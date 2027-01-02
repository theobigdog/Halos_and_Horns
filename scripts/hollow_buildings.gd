# Enterable buildings, built procedurally: real door and window openings, floors,
# stairs/ramps and roofs, so angels and demons can walk in and out (Ted's wife's
# Creative note, Nov 25). Map piece type "building": make(kind, look) returns a
# Node3D (one merged ArrayMesh, a surface per material, plus a StaticBody3D of
# box/convex shapes on collision layer 1). Origin = bottom centre, front (main
# door) faces +Z. Meshes and shapes are cached per kind/look/quality and shared.
#
# Sizes for players: doorways >= 1.6 m wide and 2.4 m tall, steps <= 0.22 m rise
# and >= 1.3 m wide, storeys >= 2.8 m clear. Windows are open holes, so people can
# peek in. Surface detail (bricks, planks, tiles, stone) is drawn by one small
# shader from metre-scaled UVs; colours are vertex colours.
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")
const BrokenGlass = preload("res://scripts/broken_glass.gd")
const Perf = preload("res://scripts/perf.gd")

const KINDS := {
	"cottage": "Cottage",
	"townhouse": "Townhouse",
	"shop": "Corner Shop",
	"music": "Music Store",   # (Ted, Dec 1: music_store.gd)
	"bakery": "Bakery",   # (Ted, Dec 3: bakery.gd)
	"classroom": "Angel School",   # (Ted, Dec 3: classroom.gd; Dec 6: a two-story school for angels)
	"demon_school": "Demon School",   # (Ted, Dec 6: demon_school.gd)
	"demon_store": "Demon Store",   # (Ted, Dec 6: demon_store.gd)
	"barn": "Barn",
	"tavern": "Tavern (walk-in)",   # (Ted, Dec 10: "we should be able to enter a Tavern": tavern.gd)
	"computer_shop": "Computer Shop",   # (Ted, Dec 13: a tribute to a friend in IT; heaven, hell and plain looks: computer_shop.gd)
	"wayside_shrine": "Wayside shrine (holy or unholy)",   # (Dec 13: wayside_shrine.gd, four looks)
	"pawn_shop": "Hellmouth Pawn Shop",
	"forge": "Brimstone Forge",   # (Dec 13: brimstone_forge.gd; looks 0-1 hell, 2 Celestial Smithy, 3 dawn; pawn_shop.gd looks 0/2 hell, 1/3 heaven)
	"laundromat": "Infernal Laundromat",   # (Dec 13: laundromat.gd + laundromat_inside.gd; looks 0-2 hell, 3 heaven)
	"crooked_crypt": "Crooked Crypt",   # (Dec 13: crooked_crypt.gd; on a mound, a stair down to the vault; mossy, basalt, ossuary, ashen)
	"cloister": "Monastery cloister",   # (Dec 13: cloister.gd; limestone, sandstone, overgrown, snowbound)
	"pearly_gates": "Pearly Gates checkpoint (heavenly)",   # (Dec 13: pearly_checkpoint.gd, four looks, not walk-in)
	"lighthouse": "Lighthouse of the Faithful",   # (Dec 13: lighthouse.gd; a spiral stair to the gallery, lantern turns in its shader)
	"darkhouse": "Darkhouse of the Damned",   # (Dec 15: darkhouse.gd; the lighthouse's hellish twin, its beam blinds angels)
	"halo_cafe": "Halo Café",   # (Dec 13: halo_cafe.gd + halo_cafe_inside.gd; looks 0-1, 3 heaven, 2 hell)
	"butcher_shop": "Hellish Butcher Shop",   # (Dec 16: butcher_shop.gd + butcher_shop_inside.gd; the bakery's hell-side twin)
	"gallows": "Gallows (empty, climbable)",   # (Dec 13: gallows_stocks.gd, not walk-in; no noose, no lever)
	"stocks": "Stocks for two (pillory)",
	"pillory_cage": "Gibbet cage on a post (empty)",
	"outhouse": "Outhouse (walk-in)",   # (Dec 21: outhouse.gd, the door stands open; the prop of it is "outhouse_prop")
	"bone_bridge": "Bone bridge (hellish, arched)",   # (Dec 13: bone_bridge.gd, not walk-in; the lava does no harm)
	"lava_moat": "Lava moat (straight, resizable)",
	"lava_moat_corner": "Lava moat corner",
	"tree_of_life": "Tree of Life (holy, glowing orbs)",   # (Dec 13: tree_of_life.gd builds both trees, four looks each)
	"qliphoth": "Qliphoth (unholy tree, ember husks)",
	"cloud_cottage": "Cloud cottage (heavenly, timber and plaster)",   # (Dec 13: cloud_houses.gd, not walk-in)
	"cloud_villa": "Cloud villa (heavenly, modern, domed)",
	"cloud_tower": "Cloud tower (heavenly, round, winged roof)",
	"chapel": "Chapel",
	"den": "Demon Den",   # (Sara, Nov 28: "The angels have a chapel. The demons don't have any building.")
	"ruin": "Ruined House",
	# Gates (Ted, Nov 26: "make the gate into an actual gate... one closed-gate option, and an opened-gate
	# option"): not walk-in buildings, but built the same way (Creative lists them on their own).
	"gate": "Graveyard Gate (closed)",
	"gate_open": "Graveyard Gate (open)",
	"arch_gate": "Arched Gate (closed)",
	"arch_gate_open": "Arched Gate (open)",
	# Deciduous trees (Ted's wife, Nov 26): grown in trees.gd, placed like the rest.
	"oak": "Oak tree",
	"swing_oak": "Big oak (a branch for a rope swing)", "swing_oak_rope": "Big oak with a rope swing",
	"birch": "Birch tree",
	# (Sara, Nov 28, with pictures: more kinds of tree)
	"maple": "Maple tree",
	"park_round": "Street tree (round clumps)",
	"park_oval": "Street tree (tall oval)",
	"arborvitae": "Arborvitae",
	"palm": "Palm tree",
	# (Ted, Dec 2: what grows in the ground is scenery, not a disguise: plants.gd)
	"bush": "Bush",
	"bush_flowering": "Flowering bush",
	"flowers_daisies": "Daisies",
	"flowers_tulips": "Tulips",
	"fern": "Fern",
	"evil_grass": "Cinder grass",
	"evil_fingers": "Grave fingers",
	"evil_weed": "Barbed creeper",
	"evil_eyes": "Watchers (eyeball flowers)",
	"evil_grass_tall": "Cinder grass (tall)",   # (Ted, Dec 6: flora_garden.gd / flora_divine.gd / evil_flora.gd)
	"evil_grass_giant": "Cinder reeds (giant)",
	"flowers_roses_climbing": "Climbing roses (trellis)",
	"flowers_rose_bush": "Rose bush",
	"flowers_wild": "Wildflowers",
	"flowers_lavender": "Lavender",
	"flowers_sunflowers": "Sunflowers",
	"flowers_hollyhocks": "Hollyhocks",
	"flowers_bed_round": "Round flower bed",
	"flowers_roses_red": "Roses (red)",   # (Dec 10: flora_garden.gd)
	"flowers_roses_pink": "Roses (pink)",
	"flowers_roses_white": "Roses (white)",
	"flowers_roses_yellow": "Roses (yellow)",
	"flowers_rose_arch": "Rose arch (walk under)",
	"divine_lilies": "Glowing lilies (heavenly)",
	"divine_gilded_bush": "Gilded bush (golden leaves)",
	"divine_cloud_blossom": "Cloud-blossom tree",
	"divine_halo_flowers": "Halo flowers",
	"divine_feather_fern": "Angel-feather fern",
	"divine_starbells": "Starbells",
	"evil_lily": "Hellfire lilies",
	"evil_rose": "Blood roses",
	"evil_snapper": "Gnashers",
	"evil_toadstools": "Brimstone toadstools",
	"evil_ooze": "Oozing inkcaps",
	"evil_puffballs": "Pustule puffballs",
	"evil_bush_small": "Thornbush (small)",
	"evil_bush_med": "Bleeding-heart bush",
	"evil_bush_large": "Ember bramble (large)",
	# (Ted, Dec 1: trees for the demons: evil_flora.gd)
	"evil_tree_small": "Claw sapling (small evil tree)",
	"evil_tree_med": "Weeping cinder (medium evil tree)",
	"evil_tree_large": "Hellwood (large evil tree)",
	# Road signs (Ted, Nov 27): road_signs.gd
	"sign_stop": "Stop sign",
	"sign_yield": "Yield sign",
	"sign_speed": "Speed limit sign",
	"sign_noentry": "Do Not Enter sign",
	"sign_oneway": "One Way sign",
	"sign_noparking": "No Parking sign",
	"sign_crossing": "Pedestrian crossing sign",
	"sign_deadend": "Dead End sign",
	"sign_railroad": "Railroad crossing sign",
	"sign_demons": "Demon crossing sign",
	# (Ted's wife, Nov 27: "a version of dumpster that is open and can be entered by angels and demons")
	"dumpster_open": "Dumpster (open, climb in)",
	"waterfall": "Waterfall",   # (Ted, Dec 2 / Dec 8: waterfall.gd)
	# (Sara, Nov 27: curbs, straight and 90 degree: curbs.gd)
	"curb": "Curb (straight)",
	"curb_corner": "Curb (90° corner)",
	"curb_post": "Curb (square corner)",
	"curb_inner": "Curb (inside corner)",
	# Dec 13 (Ted: lights "with a demon theme, and then some matching ones with an angel theme"): holy_lights.gd
	"holy_street_lamp": "Heavenly street lamp (marble, haloed globe)",
	"hell_street_lamp": "Hellish street lamp (iron, skull, ember cage)",
	"holy_sconce": "Heavenly wall sconce (golden wings)",
	"hell_sconce": "Hellish wall sconce (horned skull, coals)",
	"holy_chandelier": "Heavenly chandelier (golden halo of candles)",
	"hell_chandelier": "Hellish chandelier (iron wheel, horns, skull)",
	"holy_candelabra": "Heavenly candelabra (standing, gold and marble)",
	"hell_brazier": "Hellish brazier (clawed tripod, coals)",
	"holy_path_light": "Heavenly path light (orb in a halo)",
	"hell_path_light": "Hellish path light (ribcage ember)",
	# (Ted, Nov 29: hooks to hang things on the walls: hooks.gd)
	"hook_wall": "Wall hook (forged iron)",
	"hook_coat": "Coat hook (double, brass)",
	"hook_pegs": "Peg rail (four wooden pegs)",
	"hook_nail": "Nail in the wall",
	"hook_bracket": "Wall bracket (arm with a hook)",
	"hook_ceiling": "Ceiling hook on a chain",
	"hook_rail": "Butcher's rail (three S-hooks)",
	# (Sara, Dec 10: playground pieces, playground.gd / fountain.gd; rides.gd turns the two rides from the wall clock)
	"fountain": "Fountain (tiered stone)",
	"picnic_table": "Picnic table",
	"slide": "Playground slide",
	"swingset": "Swingset",
	"jungle_gym": "Jungle gym (climbing frame)",
	"rope_swing": "Rope swing (hang it under a branch)",
	"monkey_bars": "Monkey bars",   # (Ted, Dec 13: playground.gd; a ladder at each end climbs onto the rungs)
	"hoop_wall": "Basketball hoop (on a wall)",   # (Dec 21: hoops.gd; back flat at z = 0, the rim 3.05 m over its origin)
	"hoop_pole": "Basketball hoop on a pole",
	"volley_net": "Volleyball net",   # (Dec 22: volley_net.gd; the net alone, on sand, on a gym floor)
	"volley_sand": "Volleyball net on a sand court",
	"volley_gym": "Volleyball net on a gym floor",
	"lamp_post_1": "Cast-iron lamp post (one lantern)",   # (Dec 22: street_lamps.gd; labels as in its KINDS)
	"lamp_post_2": "Cast-iron lamp post (two lanterns)",
	"lamp_post_3": "Cast-iron lamp post (three lanterns)",
	"lamp_post_5": "Cast-iron lamp post (five lanterns)",
	"firepit_stone": "Fire pit, stacked stone ring",   # (Dec 22: firepit.gd; burning, out, or lit from dusk to dawn)
	"firepit_paver": "Fire pit, square paver",
	"firepit_bowl": "Fire pit, steel bowl",
	# (Ted, Dec 22: the lava swamp, swamp_pieces.gd: labels as in its KINDS; the stump and the skull are hollow)
	"swamp_stump": "Great burnt stump (walk-in)",
	"bone_rib": "Giant rib", "bone_ribcage": "Giant rib cage (walk under)", "bone_spine": "Giant backbone (rearing up)",
	"bone_skull": "Giant demon skull (hollow)", "bone_heap": "Heap of giant bones",
	"swamp_tree_snag": "Burnt tree: tall snag", "swamp_tree_split": "Burnt tree: split trunk", "swamp_tree_stump": "Burnt tree: low stump",
	# (Ted, Dec 10: nine more fountains, three sizes x holy / evil / neutral: fountains.gd; labels as in its KINDS)
	"fountain_small_neutral": "Fountain, small (octagonal stone)",
	"fountain_small_holy": "Fountain, small, holy (shell and golden dove)",
	"fountain_small_evil": "Fountain, small, evil (horned skull, blood)",
	"fountain_medium_neutral": "Fountain, medium (square pool, tall jet)",
	"fountain_medium_holy": "Fountain, medium, holy (winged golden halo)",
	"fountain_medium_evil": "Fountain, medium, evil (skull totem, black ichor)",
	"fountain_large_neutral": "Fountain, large (quatrefoil, bronze frogs)",
	"fountain_large_holy": "Fountain, large, holy (angel, marble and gold)",
	"fountain_large_evil": "Fountain, large, evil (demon skull, blood cauldron)",
	"merry_go_round": "Merry-go-round (spins)",
	"carousel": "Carousel (turns; figures rise and fall)",
	# (Dec 10, the map builder's S1-S3: disco.gd / dance_floor.gd, both from the wall clock)
	"disco_ball": "Disco ball (hanging, spins)",
	"disco_ball_stand": "Disco ball on a stand (spins)",
	"dance_floor": "Light-up dance floor",
	# (Dec 10: stackable cabin logs and a log sandbox, log_cabin.gd; labels as in its KINDS)
	"cabin_log_1": "Cabin log (1 m between notches)",
	"cabin_log_2": "Cabin log (2 m between notches)",
	"cabin_log_3": "Cabin log (3 m between notches)",
	"cabin_log_4": "Cabin log (4 m between notches)",
	"cabin_log_6": "Cabin log (6 m between notches)",
	"sandbox": "Sandbox (log frame, sand)",
	"sand_pile": "Sand pile (resizable)",   # (Dec 11, a map builder's note: sand_pile.gd)
	# (Ted, Dec 10: powerables: triggers, power_triggers.gd; labels as in its KINDS; power_links.gd wires them)
	"power_lever_wall_modern": "Lever on a wall (modern, industrial)",
	"power_lever_wall_medieval": "Lever on a wall (medieval, iron on oak)",
	"power_lever_floor_modern": "Floor lever (modern, steel)",
	"power_lever_floor_medieval": "Floor lever (medieval, pole in a stone block)",
	"power_button_modern": "Push button (modern, wall box)",
	"power_button_medieval": "Push button (medieval, carved stone)",
	"power_button_bell": "Service bell (stands on a counter, rings when pressed)",
	"power_plate_modern": "Pressure plate, floor (modern: stand on it)",
	"power_plate_medieval": "Pressure plate, floor (medieval: stand on it)",
	"power_plate_wall_modern": "Pressure plate, wall (modern: bump into it)",
	"power_plate_wall_medieval": "Pressure plate, wall (medieval: bump into it)",
	"power_plate_ceiling_modern": "Pressure plate, ceiling (modern: hit it with your head)",
	"power_plate_ceiling_medieval": "Pressure plate, ceiling (medieval: hit it with your head)",
	"power_pull_modern": "Pull cord (modern, ceiling, T-handle)",
	"power_pull_medieval": "Bell pull (medieval, ceiling)",
	"power_wheel_modern": "Valve wheel (modern, wall)",
	"power_wheel_medieval": "Windlass wheel (medieval, wall)",
	# (Ted, Dec 17: "generic, non-enterrable, demon and angel houses": holy_houses.gd, a theme over the village,
	# town and walk-in buildings; solid, two looks each. Labels as in its KINDS.)
	"holy_home_a": "Heavenly Home A", "hell_home_a": "Hellish Home A",
	"holy_home_b": "Heavenly Home B", "hell_home_b": "Hellish Home B",
	"holy_blacksmith": "Heavenly Blacksmith", "hell_blacksmith": "Hellish Blacksmith",
	"holy_tavern": "Heavenly Tavern", "hell_tavern": "Hellish Tavern",
	"holy_archery": "Heavenly Archery range", "hell_archery": "Hellish Archery range",
	"holy_lumbermill": "Heavenly Lumber mill", "hell_lumbermill": "Hellish Lumber mill",
	"holy_barracks": "Heavenly Barracks", "hell_barracks": "Hellish Barracks",
	"holy_castle": "Heavenly Castle", "hell_castle": "Hellish Castle",
	"holy_church": "Heavenly Church", "hell_church": "Hellish Church",
	"holy_market": "Heavenly Market", "hell_market": "Hellish Market",
	"holy_windmill": "Heavenly Windmill", "hell_windmill": "Hellish Windmill",
	"holy_watermill": "Heavenly Watermill", "hell_watermill": "Hellish Watermill",
	"holy_well": "Heavenly Well", "hell_well": "Hellish Well",
	"holy_cottage": "Heavenly Cottage (solid)", "hell_cottage": "Hellish Cottage (solid)",
	"holy_townhouse": "Heavenly Townhouse (solid)", "hell_townhouse": "Hellish Townhouse (solid)",
	"holy_town_a": "Heavenly Town building A", "hell_town_a": "Hellish Town building A",
	"holy_town_c": "Heavenly Town building C", "hell_town_c": "Hellish Town building C",
	"holy_town_e": "Heavenly Town building E", "hell_town_e": "Hellish Town building E",
	"hell_gate": "Gate to Hell (hellish)",   # (Ted, Dec 20: hell_gate.gd, the Pearly Gates' counterpart; four looks, not walk-in)
	# (Ted, Dec 20: contemporary and medieval wall sconces, wall_sconces.gd; labels as in holy_lights.gd's KINDS)
	"sconce_modern_updown": "Contemporary wall sconce (up-and-down light)",
	"sconce_modern_globes": "Contemporary wall sconce (two glass globes)",
	"sconce_modern_shade": "Contemporary wall sconce (swing arm, linen shade)",
	"sconce_medieval_torch": "Medieval wall sconce (torch in an iron cage)",
	"sconce_medieval_candles": "Medieval wall sconce (three candles, wrought iron)",
	"sconce_medieval_mirror": "Medieval wall sconce (candle and tin reflector)",
	# (Ted, Dec 20: too small to be a disguise: small_things.gd)
	"apple": "Apple",
	"coconut": "Coconut, giant",   # (23 cm across, out of its husk; the life-size ones: tropical_fruit.gd)
	"sandbox_sifter": "Sand sifter",
	"sandbox_shovel": "Toy shovel",
	# (Dec 22: the ash daylight pieces, ash_stone.gd: a great tree of stacked stone, slabs, a pillar, flame-grass)
	"stone_tree": "Great stone tree (ember seams)",
	"slab_mound_small": "Slab mound, small", "slab_mound_large": "Slab mound, large (climbable, hollow)",
	"slab_ledge_low": "Slab ledge, low", "slab_ledge_mid": "Slab ledge, middle", "slab_ledge_high": "Slab ledge, high",
	"stone_pillar_leaning": "Leaning rock pillar",
	"flame_grass": "Flame-grass (patch)", "flame_grass_strip": "Flame-grass (strip)",
	# (Dec 23: the maps Snowed In and Last Call: winter_pieces.gd, neon_signs.gd, wet_street.gd; labels as in their KINDS)
	"winter_tree": "Decorated winter tree", "light_string": "String of colored lights",
	"neon_sign": "Neon sign (flat on a wall)", "neon_blade": "Neon sign (stands out from a wall)", "neon_arch": "Neon street arch", "neon_wall": "Wall of lights",
	"wet_street": "Rain-wet shine (lay it over a street)",
	"log_lodge": "Log Cabin (walk-in)",   # (Dec 23: log_lodge.gd, log_lodge_inside.gd)
	# (Dec 23: more shapes of palm: palms.gd)
	"palm_curl": "Palm tree, corkscrew", "palm_swept": "Palm tree, windswept", "palm_low": "Palm tree, blown over", "palm_pair": "Palm tree, pair",
	"palm_tall": "Palm tree, tall", "palm_young": "Palm tree, young",
	# (Dec 23: fruit too small to be a disguise: tropical_fruit.gd, small_things.gd)
	"fruit_coconut_green": "Coconut, green", "fruit_coconut_brown": "Coconut, brown, in its husk", "fruit_coconut_shelled": "Coconut, out of its husk", "fruit_coconut_half": "Coconut, cut in half", "fruit_coconut_green_half": "Coconut, green, cut in half",
	"fruit_watermelon_slice": "Watermelon, a slice", "fruit_pineapple": "Pineapple", "fruit_mango": "Mango", "fruit_mango_cut": "Mango, cut in cubes",
	"fruit_banana": "Banana, yellow", "fruit_banana_green": "Banana, green", "fruit_banana_hand": "Bananas, a yellow hand", "fruit_banana_hand_green": "Bananas, a green hand",
	"fruit_banana_scale": "Banana for size comparison, life size",
	# (Dec 24: Ash Island's burnt trees: ash_stone.gd, ash_wood.gd; labels as in its KINDS)
	"charred_snag": "Charred tree: tall snag", "charred_leaning": "Charred tree: leaning, bare limbs", "charred_hollow": "Charred tree: split trunk (hollow)",
	"charred_fallen": "Charred tree: fallen trunk", "charred_stump": "Charred tree: stump with roots",
	"table_tomb": "Table tomb", "leaf_fall": "Falling autumn leaves", "mourning_angel": "Mourning statue", "dry_grass": "Dry autumn grass (patch)",   # (Dec 23: acre_pieces.gd)
	# (Dec 23: the dungeon's columns, vaults, archways, stair, hearth: undercroft_pieces.gd; labels as in its KINDS)
	"uc_arch": "Round archway in a wall", "uc_crawl": "Crawl hole in a wall (demons only)", "uc_column": "Stone column", "uc_column_tall": "Stone column, tall",
	"uc_vault": "Vaulted ceiling bay", "uc_stair": "Great stone stair", "uc_hearth": "Great hearth (burning)", "uc_wine_rack": "Wine rack",
	"uc_niche": "Candle niche (for a wall)", "uc_door_arch": "Stepped portal in a wall", "uc_runner": "Long carpet, faded red",
	# (Jan 1 2027: the height on Restless Acre: acre_heights.gd; labels as in its KINDS)
	"acre_bell_tower": "Old bell tower (climb the stair)", "acre_rope_bridge": "Rope-bridge, high up", "acre_staging": "Plank deck for a crypt's roof",
	"acre_coffin_chute": "Coffin chute (slide down)", "acre_catacomb": "Catacomb with two open graves (needs land to dig in)",
	# (Dec 23: the maps Cloud Nine and The Last Resort: day_pieces.gd; labels as in their KINDS)
	"glory_rotunda": "Golden-domed rotunda (open pavilion)", "glory_cupola": "Golden cupola (small open turret)",
	"cascade_stair": "Marble stair with a waterfall down the middle", "cascade_rill": "Marble water channel", "cascade_pool": "Turquoise pool (half round, wade in)", "cascade_pool_slim": "Turquoise pool (narrow: the steps go past it)",
	"garden_wall": "Marble garden wall", "garden_steps": "Marble steps", "gilt_balustrade": "Golden balustrade", "garden_pier": "Marble pier with a golden finial",
	"cumulus_bank": "Cloud bank (long, low)", "cumulus_tower": "Cloud tower (tall heap)", "cumulus_puff": "Cloud puff (small)",
	"beach_bar": "Beach bar, Sin & Tonic (walk-in)",   # (Dec 24: beach_bar.gd)
	"resort_hotel": "Resort hotel (open lobby, terrace up a stair)", "resort_pool": "Resort pool (wade in)",
	"beach_parasol": "Beach parasol (big, striped)", "beach_jetty": "Wooden jetty (one length)", "beach_jetty_end": "Wooden jetty (its head, with a ladder)", "rowing_boat": "Rowing boat", "lifeguard_tower": "Lifeguard tower (climb up)", "resort_sign": "Resort sign (The Last Resort)", "surf_rack": "Surfboard rack", "beach_foam": "Sea foam (lay it on the water)",
	# (Dec 25: the map Cherub Day Care: day_care_pieces.gd; labels as in its KINDS)
	"dc_wall": "Giant nursery wall (and its floor, its ceiling)", "dc_block": "Giant building block", "dc_crib": "Giant crib", "dc_toy_chest": "Giant toy chest (climb in)",
	"dc_bookcase": "Giant bookcase (climb the books)", "dc_track": "Giant toy railway track", "dc_train": "Giant toy train", "dc_mobile": "Giant nursery mobile (hangs from a ceiling)",
	"yard_garage": "Garage, open (walk through)", "folding_table": "Folding table (yard sale)", "sale_sign": "Lawn sign (yard sale)", "clothes_rack": "Clothes rack (yard sale)",   # (Dec 25: everything_must_go_pieces.gd)
	"sale_banner": "Banner over a street (Everything Must Go)", "tree_house": "Tree house on stilts (climb up)", "trampoline": "Trampoline (put a bouncy pad in it)", "tube_man": "Dancing tube man",
	# (Dec 25: the map Well Done, a restaurant and its kitchen: well_done_pieces.gd; labels as in its KINDS)
	"wd_wall": "Wall facing (kitchen, dining room, freezer, storeroom)", "wd_opening": "Doorway or low hatch in a wall facing",
	"wd_ceiling": "Ceiling (kitchen, dining room, freezer, storeroom)", "wd_oven": "Great oven (run through)",
	"wd_range": "Great range under a copper hood", "wd_rack": "Storage rack", "wd_sign": "Restaurant sign", "wd_stage": "Small stage with a curtain",
	"wd_train": "Little train on its track, the Hot Line (nobody can be it)",   # (Dec 28: well_done_train.gd)
	# (Dec 25: courts for net games, net_courts.gd; what lies about on them, net_gear.gd; labels as in their KINDS)
	"tennis_court": "Tennis court", "tennis_net": "Tennis net (on its own feet)", "badminton_court": "Badminton court", "badminton_net": "Badminton net (on its own feet)",
	"pickle_court": "Pickleball court", "pickle_net": "Pickleball net (on its own feet)", "pong_table": "Table tennis table", "pong_net": "Table tennis net (for any table)",
	"umpire_chair": "Umpire's chair (climb up)",
	"hot_tub": "Hot tub (get in)",   # (Dec 25: hot_tub.gd)
	"sport_racket_tennis": "Tennis racket and ball", "sport_racket_badminton": "Badminton racket and shuttlecock", "sport_paddle_pickle": "Pickleball paddle and ball",
	"sport_paddle_pong": "Table tennis bat and ball", "sport_ball_can": "Can of tennis balls",
	# (Dec 25: the map Do Not Touch, a museum: museum_pieces.gd; labels as in its KINDS)
	"mu_wall": "Museum wall facing", "mu_opening": "Museum doorway", "mu_hatch": "Museum staff hatch (both teams, crouching)",
	"mu_vent": "Museum vent (demons only)", "mu_ceiling": "Museum ceiling", "mu_dome": "Museum dome (glass, with its ceiling)",
	"mu_column": "Museum column", "mu_dino": "Dinosaur skeleton on a plinth", "mu_pedestal": "Museum pedestal",
	"mu_case": "Glass case (open at the back)", "queue_rope": "Queue rope on posts", "mu_desk": "Ticket desk",
	"mu_label": "Museum label (for a wall or pedestal)", "mu_sign": "Museum sign", "mu_shelf": "Gift shop shelf",
	"mu_stair": "Museum stair (one flight, with its landing)", "mu_balcony": "Museum balcony floor", "mu_doors": "Museum front doors or loading door (shut)", "mu_bell": "Alarm bell (rings when a switch it is linked to is worked)",
	"mu_crates": "Shipping crates with a way through (both teams, crouching)",
	# (Dec 26: the map Choir Practice, an opera house: choir_pieces.gd; labels as in its KINDS)
	"choir_wall": "Opera house wall facing", "choir_opening": "Opera house doorway", "choir_hatch": "Opera house hatch (both teams, crouching)",
	"choir_vent": "Opera house vent (demons only)", "choir_ceiling": "Opera house ceiling", "choir_dome": "Opera house ceiling with its painted dome",
	"choir_column": "Opera house column (under a balcony)", "choir_balcony": "Opera house balcony (a horseshoe with boxes)",
	"choir_stair": "Opera house stair (one flight, with its landing)", "choir_loft": "Organ loft with its stair",
	"choir_stage": "Stage over its trap room", "choir_pit": "Orchestra pit's walls and rail", "choir_bridge": "Fly bridge over a stage",
	"choir_seats": "Row of folding theater seats (bolted down)", "choir_curtain": "Stage curtain (shuts and opens with a switch it is linked to)",
	"choir_scene": "Painted scenery", "choir_drape": "Side drape of a stage", "choir_runner": "Peacock carpet", "choir_sign": "Opera house sign or playbill",
	"choir_doors": "Opera house front doors (shut)",
	"choir_organ": "Great Organ (the arch of a stage)", "choir_keys": "Organ console (played with a switch it is linked to)",
	"snowball": "Snowball (in a drift)", "snowball_big": "Big snowball (in a drift)",   # (Dec 26: no props any more: small_things.gd)
	# (Dec 26: the map Halo Works, a factory: halo_works_pieces.gd; labels as in its KINDS)
	"hw_wall": "Factory wall facing", "hw_window": "Factory wall with arched windows", "hw_door": "Factory doorway",
	"hw_hatch": "Factory service hatch (both teams, crouching)", "hw_vent": "Factory vent (demons only)",
	"hw_belt": "Belt openings in a factory wall (both teams)", "hw_belt_low": "Small belt openings in a factory wall (demons only)",
	"hw_arcade": "Factory arcade (open arches over a rail)", "hw_ceiling": "Factory ceiling",
	"hw_catwalk": "Catwalk", "hw_stair": "Catwalk stair", "hw_press": "The Great Press (stamps when a switch it is linked to is worked)",
	"hw_pot": "Foundry pot", "hw_wheel": "Polishing bench", "hw_rail": "Overhead rail with halos", "hw_sign": "Factory sign",
	# (Dec 25: rides that carry what is on them, conveyor_belt.gd and big_wheel.gd; labels as in rides.gd KINDS)
	"conveyor_belt": "Conveyor belt (a loop; carries what's on it)", "big_wheel": "Big wheel (turns; ride in its cabins)",
	# (Dec 26: the map No Refunds, a funfair: funfair_pieces.gd; labels as in its KINDS)
	"nr_tent": "Fair tent (roof on poles, 9 m)", "nr_canvas": "Fair tent wall (any length)", "nr_stall": "Fair stall (food or prizes)", "nr_kiosk": "Fair ticket kiosk", "nr_striker": "Bell and hammer game (link it to a button)", "nr_wagon": "Fair staff wagon", "nr_stage": "Fair stage (crawl under it)", "nr_gate": "Fair gate (No Refunds)",
	# (Dec 26: the map Take a Number, a waiting room and the offices behind it: office_pieces.gd; labels as in its KINDS)
	"tn_wall": "Office wall facing", "tn_opening": "Office doorway", "tn_hatch": "Office staff hatch (both teams, crouching)", "tn_vent": "Office vent (demons only)",
	"tn_window": "Office windows with blinds", "tn_glass": "Office glass wall or railing", "tn_floor": "Office floor (carpet, vinyl)", "tn_ceiling": "Office ceiling with lamps",
	"tn_stair": "Office stair (3.2 m, with its landing)", "tn_deck": "Office upper floor", "tn_counter": "Office counter with its glass", "tn_board": "Number board with a clock",
	"tn_ticket": "Ticket machine", "tn_cubicle": "Cubicle wall", "tn_desk": "Office desk", "tn_shelf": "File shelf up to the ceiling", "tn_pigeon": "Pigeonholes for letters",
	"tn_exit": "Door frame that says EXIT", "tn_snack": "Snack machine (scenery)", "tn_complaints": "Complaints window (shut)", "tn_plant": "Office plant in a tub", "tn_sign": "Office sign or poster", "tn_duct": "Office air duct (demons only)", "tn_lift": "Elevator (shut)", "tn_speaker": "Office loudspeaker (says something when a switch it is linked to is worked)", "tn_small": "Office desk things",
	# (Dec 26: the map Lost & Found, a lost-property warehouse: lost_pieces.gd; labels as in its KINDS)
	"lf_barn": "Great barn from the inside (56 x 48 m)", "lf_wall": "Barn partition", "lf_opening": "Barn doorway",
	"lf_hatch": "Barn staff hatch (both teams, crouching)", "lf_vent": "Barn vent (demons only)", "lf_beltgate": "Baggage hatches for a conveyor belt",
	"lf_doors": "Great barn doors (shut)", "lf_rack": "Big rack (walk on it, crawl under it)", "lf_deck": "Gallery floor", "lf_rail": "Gallery railing",
	"lf_post": "Gallery post", "lf_stair": "Gallery stair", "lf_mount": "Mount Sock", "lf_umbrella": "Hanging umbrella (stand on it)",
	"lf_counter": "Claims counter with a bell", "lf_sign": "Hanging sign (lost property)",
	# (Dec 27: snow that stays where it is, beside the props of the same names: small_things.gd)
	"snowball_bare": "Snowball, no drift (scenery)", "snowball_small": "Small snowball (scenery)", "snowman": "Snowman (scenery)", "snowman_angel": "Snowman angel (scenery)", "snowman_demon": "Snowman demon (scenery)",
	# (Dec 27: the lava swamp's playing field: swamp_field.gd, by way of swamp_pieces.gd; labels as in their KINDS)
	"basalt_hill": "Basalt columns (a hill to climb)", "basalt_ring": "Basalt columns (a ring with a hollow)", "basalt_tall": "Basalt columns (tall)",
	"basalt_road": "Basalt columns (up to a road)",
	"backbone_road_west": "Backbone high road (long and level)", "backbone_road_east": "Backbone high road (down to the ground)", "backbone_road_skull": "Backbone high road (with four steps)",
	"lava_tube_w": "Lava tube (thick blocks)", "lava_tube_e": "Lava tube (thin flows)", "lava_tube_n": "Lava tube (small columns)",
	"picker_shack": "Bone picker's shack (on stilts, walk-in)",
	"blanket": "Blanket, sheet or picnic blanket (any size)",   # (Dec 27: blanket_props.gd)
	"sticker": "Sticker or price tag (type on it)",   # (Dec 27: sticker_props.gd)
	# (Dec 29: everyday ceiling lamps, ceiling_lamps.gd; labels as in holy_lights.gd's KINDS)
	"chandelier_wheel": "Medieval chandelier (wagon wheel, candles)",
	"ceiling_enamel": "Contemporary ceiling lamp (enamel shade)",
	"ceiling_globes": "Contemporary ceiling lamp (glass globes)",
	"hw_mill": "The Horn Mill (another pair of horns each time a switch it is linked to is worked)",   # (Dec 30: horn_mill.gd)
	"cloud_step": "Cloud step (only angels can stand on it)", "ember_vent": "Ember vent (throws demons up)",   # (Jan 1: sky_pieces.gd)
	"sr_landing": "Stairway landing (marble)", "sr_ramp": "Scaffold ramp", "sr_flight": "Broken marble flight", "sr_scaffold": "Scaffold tower", "sr_sign": "Site sign",   # (stair_pieces.gd)
}
const GATES := ["gate", "gate_open", "arch_gate", "arch_gate_open"]
const TREES := ["oak", "birch", "maple", "park_round", "park_oval", "arborvitae", "palm", "evil_tree_small", "evil_tree_med", "evil_tree_large", "swing_oak", "swing_oak_rope",
		"palm_curl", "palm_swept", "palm_low", "palm_pair", "palm_tall", "palm_young"]
const SIGNS := ["sign_stop", "sign_yield", "sign_speed", "sign_noentry", "sign_oneway", "sign_noparking",
		"sign_crossing", "sign_deadend", "sign_railroad", "sign_demons"]
static var RoadSigns: GDScript:
	get:
		if RoadSigns == null:
			RoadSigns = load("res://scripts/road_signs.gd")
		return RoadSigns
static var Curbs: GDScript:
	get:
		if Curbs == null:
			Curbs = load("res://scripts/curbs.gd")
		return Curbs
const CURBS := ["curb", "curb_corner", "curb_post", "curb_inner"]
const HOLY_LIGHTS := ["holy_street_lamp", "hell_street_lamp", "holy_sconce", "hell_sconce", "holy_chandelier", "hell_chandelier",
	"holy_candelabra", "hell_brazier", "holy_path_light", "hell_path_light",
	"sconce_modern_updown", "sconce_modern_globes", "sconce_modern_shade", "sconce_medieval_torch", "sconce_medieval_candles", "sconce_medieval_mirror",
	"lamp_post_1", "lamp_post_2", "lamp_post_3", "lamp_post_5",
	"chandelier_wheel", "ceiling_enamel", "ceiling_globes"]
static var Hooks: GDScript:
	get:
		if Hooks == null:
			Hooks = load("res://scripts/hooks.gd")
		return Hooks
static var RoofSolids: GDScript:
	get:
		if RoofSolids == null:
			RoofSolids = load("res://scripts/roof_solids.gd")
		return RoofSolids
static var Plants: GDScript:
	get:
		if Plants == null:
			Plants = load("res://scripts/plants.gd")
		return Plants
# What grows in the ground (Ted, Dec 2: never a disguise): plants.gd
const PLANTS := ["bush", "bush_flowering", "flowers_daisies", "flowers_tulips", "fern", "evil_grass", "evil_fingers", "evil_weed", "evil_eyes",
		"evil_lily", "evil_rose", "evil_snapper", "evil_toadstools", "evil_ooze", "evil_puffballs", "evil_bush_small", "evil_bush_med", "evil_bush_large",
		"evil_grass_tall", "evil_grass_giant", "flowers_roses_climbing", "flowers_rose_bush", "flowers_wild", "flowers_lavender", "flowers_sunflowers", "flowers_hollyhocks", "flowers_bed_round", "divine_lilies", "divine_gilded_bush", "divine_cloud_blossom", "divine_halo_flowers", "divine_feather_fern", "divine_starbells",
		"flowers_roses_red", "flowers_roses_pink", "flowers_roses_white", "flowers_roses_yellow", "flowers_rose_arch"]
const HOOKS := ["hook_wall", "hook_coat", "hook_pegs", "hook_nail", "hook_bracket", "hook_ceiling", "hook_rail"]
static var SmallThings: GDScript:
	get:
		if SmallThings == null:
			SmallThings = load("res://scripts/small_things.gd")
		return SmallThings
static var Waterfall: GDScript:
	get:
		if Waterfall == null:
			Waterfall = load("res://scripts/waterfall.gd")
		return Waterfall
const WATERFALLS := ["waterfall"]
static var Playground: GDScript:
	get:
		if Playground == null:
			Playground = load("res://scripts/playground.gd")
		return Playground
const PLAYGROUND := ["fountain", "picnic_table", "slide", "swingset", "jungle_gym", "rope_swing", "monkey_bars",
		"fountain_small_neutral", "fountain_small_holy", "fountain_small_evil", "fountain_medium_neutral", "fountain_medium_holy",
		"fountain_medium_evil", "fountain_large_neutral", "fountain_large_holy", "fountain_large_evil"]
# Every fountain: what takes the "dry" key and Creative's "Flowing" box (fountain.gd, fountains.gd set_flowing)
const FOUNTAINS := ["fountain", "fountain_small_neutral", "fountain_small_holy", "fountain_small_evil", "fountain_medium_neutral",
		"fountain_medium_holy", "fountain_medium_evil", "fountain_large_neutral", "fountain_large_holy", "fountain_large_evil"]
static var Rides: GDScript:
	get:
		if Rides == null:
			Rides = load("res://scripts/rides.gd")
		return Rides
const RIDES := ["merry_go_round", "carousel", "conveyor_belt", "big_wheel"]
static var Disco: GDScript:
	get:
		if Disco == null:
			Disco = load("res://scripts/disco.gd")
		return Disco
static var DanceFloor: GDScript:
	get:
		if DanceFloor == null:
			DanceFloor = load("res://scripts/dance_floor.gd")
		return DanceFloor
const PARTY := ["disco_ball", "disco_ball_stand", "dance_floor"]
static var LogCabin: GDScript:
	get:
		if LogCabin == null:
			LogCabin = load("res://scripts/log_cabin.gd")
		return LogCabin
const LOGS := ["cabin_log_1", "cabin_log_2", "cabin_log_3", "cabin_log_4", "cabin_log_6", "sandbox"]   # (never scalable: the notches)
static var SandPile: GDScript:
	get:
		if SandPile == null:
			SandPile = load("res://scripts/sand_pile.gd")
		return SandPile
const SANDPILES := ["sand_pile"]
static var PowerTriggers: GDScript:   # (powerables: kinds power_*, never scalable but the service bell)
	get:
		if PowerTriggers == null:
			PowerTriggers = load("res://scripts/power_triggers.gd")
		return PowerTriggers
static var AshStone: GDScript:
	get:
		if AshStone == null:
			AshStone = load("res://scripts/ash_stone.gd")
		return AshStone
static var WinterPieces: GDScript:   # (Dec 23: the decorated tree, strings of lights)
	get:
		if WinterPieces == null:
			WinterPieces = load("res://scripts/winter_pieces.gd")
		return WinterPieces
static var NeonSigns: GDScript:   # (Dec 23)
	get:
		if NeonSigns == null:
			NeonSigns = load("res://scripts/neon_signs.gd")
		return NeonSigns
static var WetStreet: GDScript:   # (Dec 23)
	get:
		if WetStreet == null:
			WetStreet = load("res://scripts/wet_street.gd")
		return WetStreet
static var Blankets: GDScript:   # (Dec 27: made again at its size)
	get:
		if Blankets == null:
			Blankets = load("res://scripts/blanket_props.gd")
		return Blankets
static var Stickers: GDScript:   # (Dec 27)
	get:
		if Stickers == null:
			Stickers = load("res://scripts/sticker_props.gd")
		return Stickers
static var LogLodge: GDScript:   # (Dec 23)
	get:
		if LogLodge == null:
			LogLodge = load("res://scripts/log_lodge.gd")
		return LogLodge
static var DayPieces: GDScript:   # (Dec 23: marble, clouds and beach things)
	get:
		if DayPieces == null:
			DayPieces = load("res://scripts/day_pieces.gd")
		return DayPieces
static var SnowCaps: GDScript:   # (Dec 23)
	get:
		if SnowCaps == null:
			SnowCaps = load("res://scripts/snow_caps.gd")
		return SnowCaps
static var UndercroftPieces: GDScript:   # (Dec 23: the dungeon's columns, vaults, archways, stair, hearth)
	get:
		if UndercroftPieces == null:
			UndercroftPieces = load("res://scripts/undercroft_pieces.gd")
		return UndercroftPieces
static var AcreHeights: GDScript:   # (Jan 1 2027: a bell tower, a rope-bridge, a deck on the crypt's roof, a coffin chute, a catacomb)
	get:
		if AcreHeights == null:
			AcreHeights = load("res://scripts/acre_heights.gd")
		return AcreHeights
static var WellDonePieces: GDScript:   # (Dec 25: a restaurant's walls, ovens, range, stage)
	get:
		if WellDonePieces == null:
			WellDonePieces = load("res://scripts/well_done_pieces.gd")
		return WellDonePieces
static var MuseumPieces: GDScript:   # (Dec 25: a museum's rooms, dome, dinosaur, pedestals, glass cases, queue rope)
	get:
		if MuseumPieces == null:
			MuseumPieces = load("res://scripts/museum_pieces.gd")
		return MuseumPieces
static var FunfairPieces: GDScript:   # (Dec 26: a funfair's tent, canvas walls, stalls, kiosk, bell and hammer, wagon, stage, gate)
	get:
		if FunfairPieces == null:
			FunfairPieces = load("res://scripts/funfair_pieces.gd")
		return FunfairPieces
static var OfficePieces: GDScript:   # (Dec 26: a waiting room's walls, windows, ceilings, counter, number board, file shelves)
	get:
		if OfficePieces == null:
			OfficePieces = load("res://scripts/office_pieces.gd")
		return OfficePieces
static var HaloWorksPieces: GDScript:   # (Dec 26: a factory's rooms, catwalk, press, pots)
	get:
		if HaloWorksPieces == null:
			HaloWorksPieces = load("res://scripts/halo_works_pieces.gd")
		return HaloWorksPieces
static var ChoirPieces: GDScript:   # (Dec 26: an opera house's rooms, dome, balcony, stage, seats, curtain)
	get:
		if ChoirPieces == null:
			ChoirPieces = load("res://scripts/choir_pieces.gd")
		return ChoirPieces
static var LostPieces: GDScript:   # (Dec 26: a lost-property warehouse: a great barn from the inside, racks, Mount Sock)
	get:
		if LostPieces == null:
			LostPieces = load("res://scripts/lost_pieces.gd")
		return LostPieces
static var SkyPieces: GDScript:   # (Jan 1: a cloud only angels stand on, a vent that throws demons up)
	get:
		if SkyPieces == null:
			SkyPieces = load("res://scripts/sky_pieces.gd")
		return SkyPieces
static var AcrePieces: GDScript:   # (Dec 23: the table tomb, falling leaves, the mourning statue)
	get:
		if AcrePieces == null:
			AcrePieces = load("res://scripts/acre_pieces.gd")
		return AcrePieces


# Gates, trees and signs can be resized in Creative (Ted's wife, Nov 27: "make the gates resizable"): "size" is a
# scale on each axis, like a structure's. (Walk-in buildings keep their size: floors and stairs are made to fit.)
static func scalable(kind: String) -> bool:
	if use_owners and Owners.OF.has(kind):
		return Owners.SCALABLE.has(kind)
	return kind in GATES or kind in TREES or kind in SIGNS or kind in CURBS or kind in HOOKS or kind in PLANTS or kind in SmallThings.KINDS or kind in WATERFALLS or kind in RIDES \
		or kind in FOUNTAINS or kind == "picnic_table" or kind in PARTY or kind in SANDPILES or kind in HOLY_LIGHTS or kind in WaysideShrine.KINDS or kind in CLOUD_HOUSES \
		or kind == "lava_moat" or kind == "lava_moat_corner" or kind in TreeOfLife.KINDS \
		or kind in AshStone.KINDS or (SwampPieces.has(kind) and not SwampPieces.walk_in(kind)) \
		or AcrePieces.has(kind) \
		or UndercroftPieces.has(kind) \
		or WellDonePieces.has(kind) \
		or MuseumPieces.has(kind) \
		or FunfairPieces.has(kind) \
		or OfficePieces.has(kind) \
		or HaloWorksPieces.has(kind) \
		or ChoirPieces.has(kind) \
		or LostPieces.has(kind) \
		or SkyPieces.scalable(kind) \
		or Blankets.has(kind) or Stickers.has(kind) \
		or WinterPieces.has(kind) or NeonSigns.has(kind) or WetStreet.has(kind) or DayPieces.has(kind) \
		or VolleyNet.has(kind) \
		or NetCourts.has(kind) or NetGear.has(kind) or HotTub.has(kind) \
		or kind == "power_button_bell"   # (Dec 24, 25: nets and courts are made again at their size, never stretched)
static var Trees: GDScript:
	get:
		if Trees == null:
			Trees = load("res://scripts/trees.gd")
		return Trees
static var SwingOak: GDScript:
	get:
		if SwingOak == null:
			SwingOak = load("res://scripts/swing_oak.gd")
		return SwingOak
static var HolyLights: GDScript:
	get:
		if HolyLights == null:
			HolyLights = load("res://scripts/holy_lights.gd")
		return HolyLights
static var ChapelBell: GDScript:
	get:
		if ChapelBell == null:
			ChapelBell = load("res://scripts/chapel_bell.gd")
		return ChapelBell
static var DemonDen: GDScript:
	get:
		if DemonDen == null:
			DemonDen = load("res://scripts/demon_den.gd")
		return DemonDen
static var ChapelButtress: GDScript:
	get:
		if ChapelButtress == null:
			ChapelButtress = load("res://scripts/chapel_buttress.gd")
		return ChapelButtress
static var ChapelDress: GDScript:
	get:
		if ChapelDress == null:
			ChapelDress = load("res://scripts/chapel_dress.gd")
		return ChapelDress
static var RuinHouse: GDScript:
	get:
		if RuinHouse == null:
			RuinHouse = load("res://scripts/ruin_house.gd")
		return RuinHouse
static var MusicStore: GDScript:
	get:
		if MusicStore == null:
			MusicStore = load("res://scripts/music_store.gd")
		return MusicStore
static var Bakery: GDScript:
	get:
		if Bakery == null:
			Bakery = load("res://scripts/bakery.gd")
		return Bakery
static var Classroom: GDScript:
	get:
		if Classroom == null:
			Classroom = load("res://scripts/classroom.gd")
		return Classroom
static var DemonSchool: GDScript:
	get:
		if DemonSchool == null:
			DemonSchool = load("res://scripts/demon_school.gd")
		return DemonSchool
static var DemonStore: GDScript:
	get:
		if DemonStore == null:
			DemonStore = load("res://scripts/demon_store.gd")
		return DemonStore
static var HouseKit: GDScript:   # (Ted, Dec 6: the first four buildings' detail pass)
	get:
		if HouseKit == null:
			HouseKit = load("res://scripts/house_kit.gd")
		return HouseKit
static var HouseShop: GDScript:
	get:
		if HouseShop == null:
			HouseShop = load("res://scripts/house_shop.gd")
		return HouseShop
static var HouseCottage: GDScript:
	get:
		if HouseCottage == null:
			HouseCottage = load("res://scripts/house_cottage.gd")
		return HouseCottage
static var Finish2B9: GDScript:
	get:
		if Finish2B9 == null:
			Finish2B9 = load("res://scripts/finish2_b9.gd")
		return Finish2B9
static var Finish2B12: GDScript:
	get:
		if Finish2B12 == null:
			Finish2B12 = load("res://scripts/finish2_b12.gd")
		return Finish2B12
static var Finish2B12s: GDScript:
	get:
		if Finish2B12s == null:
			Finish2B12s = load("res://scripts/finish2_b12s.gd")
		return Finish2B12s
static var HouseTownhouse: GDScript:
	get:
		if HouseTownhouse == null:
			HouseTownhouse = load("res://scripts/house_townhouse.gd")
		return HouseTownhouse
static var HouseBarn: GDScript:
	get:
		if HouseBarn == null:
			HouseBarn = load("res://scripts/house_barn.gd")
		return HouseBarn
static var Tavern: GDScript:
	get:
		if Tavern == null:
			Tavern = load("res://scripts/tavern.gd")
		return Tavern
static var ComputerShop: GDScript:
	get:
		if ComputerShop == null:
			ComputerShop = load("res://scripts/computer_shop.gd")
		return ComputerShop
static var WaysideShrine: GDScript:
	get:
		if WaysideShrine == null:
			WaysideShrine = load("res://scripts/wayside_shrine.gd")
		return WaysideShrine
static var PawnShop: GDScript:
	get:
		if PawnShop == null:
			PawnShop = load("res://scripts/pawn_shop.gd")
		return PawnShop
static var BrimstoneForge: GDScript:
	get:
		if BrimstoneForge == null:
			BrimstoneForge = load("res://scripts/brimstone_forge.gd")
		return BrimstoneForge
static var CloudHouses: GDScript:
	get:
		if CloudHouses == null:
			CloudHouses = load("res://scripts/cloud_houses.gd")
		return CloudHouses
static var Laundromat: GDScript:
	get:
		if Laundromat == null:
			Laundromat = load("res://scripts/laundromat.gd")
		return Laundromat
static var CrookedCrypt: GDScript:
	get:
		if CrookedCrypt == null:
			CrookedCrypt = load("res://scripts/crooked_crypt.gd")
		return CrookedCrypt
static var Cloister: GDScript:
	get:
		if Cloister == null:
			Cloister = load("res://scripts/cloister.gd")
		return Cloister
static var PearlyCheckpoint: GDScript:
	get:
		if PearlyCheckpoint == null:
			PearlyCheckpoint = load("res://scripts/pearly_checkpoint.gd")
		return PearlyCheckpoint
static var HellGate: GDScript:   # (Dec 20)
	get:
		if HellGate == null:
			HellGate = load("res://scripts/hell_gate.gd")
		return HellGate
static var Lighthouse: GDScript:
	get:
		if Lighthouse == null:
			Lighthouse = load("res://scripts/lighthouse.gd")
		return Lighthouse
static var Darkhouse: GDScript:   # (Dec 15)
	get:
		if Darkhouse == null:
			Darkhouse = load("res://scripts/darkhouse.gd")
		return Darkhouse
static var HaloCafe: GDScript:
	get:
		if HaloCafe == null:
			HaloCafe = load("res://scripts/halo_cafe.gd")
		return HaloCafe
static var ButcherShop: GDScript:
	get:
		if ButcherShop == null:
			ButcherShop = load("res://scripts/butcher_shop.gd")
		return ButcherShop
static var GallowsStocks: GDScript:
	get:
		if GallowsStocks == null:
			GallowsStocks = load("res://scripts/gallows_stocks.gd")
		return GallowsStocks
static var Outhouse: GDScript:   # (Dec 21)
	get:
		if Outhouse == null:
			Outhouse = load("res://scripts/outhouse.gd")
		return Outhouse
static var Hoops: GDScript:   # (Dec 21: basketball hoops)
	get:
		if Hoops == null:
			Hoops = load("res://scripts/hoops.gd")
		return Hoops
static var VolleyNet: GDScript:   # (Dec 22)
	get:
		if VolleyNet == null:
			VolleyNet = load("res://scripts/volley_net.gd")
		return VolleyNet
static var NetCourts: GDScript:   # (Dec 25: tennis, badminton, pickleball, table tennis)
	get:
		if NetCourts == null:
			NetCourts = load("res://scripts/net_courts.gd")
		return NetCourts
static var NetGear: GDScript:   # (Dec 25: the umpire's chair)
	get:
		if NetGear == null:
			NetGear = load("res://scripts/net_gear.gd")
		return NetGear
static var HotTub: GDScript:   # (Dec 25)
	get:
		if HotTub == null:
			HotTub = load("res://scripts/hot_tub.gd")
		return HotTub
static var Firepit: GDScript:   # (Dec 22)
	get:
		if Firepit == null:
			Firepit = load("res://scripts/firepit.gd")
		return Firepit
static var BoneBridge: GDScript:
	get:
		if BoneBridge == null:
			BoneBridge = load("res://scripts/bone_bridge.gd")
		return BoneBridge
static var SwampPieces: GDScript:   # (Dec 22: the lava swamp's stump, bones and burnt trees)
	get:
		if SwampPieces == null:
			SwampPieces = load("res://scripts/swamp_pieces.gd")
		return SwampPieces
static var TreeOfLife: GDScript:
	get:
		if TreeOfLife == null:
			TreeOfLife = load("res://scripts/tree_of_life.gd")
		return TreeOfLife
static var HolyHouses: GDScript:   # (Dec 17: heavenly / hellish versions of the village and town buildings)
	get:
		if HolyHouses == null:
			HolyHouses = load("res://scripts/holy_houses.gd")
		return HolyHouses
const CLOUD_HOUSES := ["cloud_cottage", "cloud_villa", "cloud_tower"]
# Creative's Appearance names and Color row label for a kind (Ted, Dec 14): the table is building_looks.gd.
static var BuildingLooks: GDScript:
	get:
		if BuildingLooks == null:
			BuildingLooks = load("res://scripts/building_looks.gd")
		return BuildingLooks
static func look_names(kind: String) -> Array:
	return BuildingLooks.names(kind)
static func color_label(kind: String, look := 0) -> String:
	return BuildingLooks.color_label(kind, look)

const T := 0.25 # wall thickness
const FLOOR := 0.15 # ground floor top

# Materials (one mesh surface each).
enum { PLASTER, BRICK, STONE, PLANKS, ROOF, TRIM, HAY, BOARDS, FLAG, TIMBER, IRON, GOLD, STAINED, ASHLAR, CHECKER, DRESSED, MARBLE, FRONTAL, WATER, SANCT, TAPESTRY, GLOW, CARVED, PAVED, STEP }

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;
uniform bool detail = true;
// PAVED (doorsteps and the chapel's porch, Ted, Dec 4: "the pavers leading into the Chapel still look like the old
// resolution"): the same AI-made flagstones as the paving ground block (ground_block.gd AI), on top only
uniform sampler2D paving_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_h : filter_linear_mipmap, repeat_enable;
varying float up_y;

void vertex() {
	up_y = NORMAL.y;
}

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// one feather of an embroidered wing: under 1 inside (p from the shoulder, the feather lying along `ang`)
float feather(vec2 p, float ang, float len, float wid) {
	vec2 q = vec2(p.x * cos(ang) + p.y * sin(ang), -p.x * sin(ang) + p.y * cos(ang));
	return length((q - vec2(len * 0.5, 0.0)) / vec2(len * 0.5, wid));
}

float seg2(vec2 p, vec2 a, vec2 b) {
	vec2 ba = b - a;
	return length(p - a - ba * clamp(dot(p - a, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0));
}
// One of six holy runes, drawn in a cell (p.x about -0.3..0.3, p.y -0.45..0.45): how far p is from its strokes.
float holy_rune(vec2 p, float id) {
	float d = 9.0;
	if (id < 0.5) {            // a figure in a robe with its arms raised (it needs its head and robe: a bare stave with two arms is a real rune with ugly owners)
		d = min(abs(length(p - vec2(0.0, 0.3)) - 0.11), min(seg2(p, vec2(0.0, 0.1), vec2(-0.29, 0.36)), seg2(p, vec2(0.0, 0.1), vec2(0.29, 0.36))));
		d = min(d, min(seg2(p, vec2(0.0, 0.14), vec2(-0.17, -0.45)), min(seg2(p, vec2(0.0, 0.14), vec2(0.17, -0.45)), seg2(p, vec2(-0.17, -0.45), vec2(0.17, -0.45)))));
	} else if (id < 1.5) {     // a halo on a staff
		d = min(abs(length(p - vec2(0.0, 0.22)) - 0.2), min(seg2(p, vec2(0.0, 0.02), vec2(0.0, -0.45)), seg2(p, vec2(-0.2, -0.2), vec2(0.2, -0.2))));
	} else if (id < 2.5) {     // a lantern: a diamond on a stem, a spark in it
		d = min(min(seg2(p, vec2(0.0, 0.45), vec2(0.25, 0.1)), seg2(p, vec2(0.25, 0.1), vec2(0.0, -0.25))), min(seg2(p, vec2(0.0, -0.25), vec2(-0.25, 0.1)), seg2(p, vec2(-0.25, 0.1), vec2(0.0, 0.45))));
		d = min(d, min(seg2(p, vec2(0.0, -0.25), vec2(0.0, -0.45)), length(p - vec2(0.0, 0.1)) - 0.02));
	} else if (id < 3.5) {     // wings: two chevrons
		d = min(min(seg2(p, vec2(-0.27, 0.1), vec2(0.0, 0.43)), seg2(p, vec2(0.0, 0.43), vec2(0.27, 0.1))), min(seg2(p, vec2(-0.27, -0.32), vec2(0.0, 0.02)), seg2(p, vec2(0.0, 0.02), vec2(0.27, -0.32))));
	} else if (id < 4.5) {     // a bow and its star
		d = seg2(p, vec2(-0.16, -0.45), vec2(-0.16, 0.45));
		vec2 q = p - vec2(-0.16, 0.18);
		d = min(d, max(abs(length(q) - 0.26), -q.x));
		d = min(d, length(p - vec2(0.16, -0.3)) - 0.03);
	} else {                   // a sun
		d = abs(length(p) - 0.13);
		d = min(d, min(min(seg2(p, vec2(0.0, 0.24), vec2(0.0, 0.45)), seg2(p, vec2(0.0, -0.24), vec2(0.0, -0.45))), min(seg2(p, vec2(0.22, 0.0), vec2(0.3, 0.0)), seg2(p, vec2(-0.22, 0.0), vec2(-0.3, 0.0)))));
	}
	return d;
}

// A window's emblem in a disc 1 wide: how much gold, how much pearl. 0 star, 1 sun, 2 wings, 3 flame, 4 moon.
vec2 emblem(vec2 p, float id) {
	float rr = length(p);
	float ang = atan(p.y, p.x);
	float em = 0.0;
	float wh = 0.0;
	if (id < 0.5) {
		float lim = 0.72 * (0.36 + 0.64 * pow(abs(cos(ang * 4.0)), 2.6));
		em = 1.0 - smoothstep(lim - 0.03, lim, rr);
		wh = 1.0 - smoothstep(0.12, 0.15, rr);
	} else if (id < 1.5) {
		em = 1.0 - smoothstep(0.3, 0.33, rr);
		float ray = abs(fract(ang * 12.0 / 6.28318) - 0.5) * 2.0;
		em = max(em, step(ray, 0.75 * (1.0 - (rr - 0.37) / 0.4)) * step(0.37, rr));
		wh = (1.0 - smoothstep(0.14, 0.17, rr)) * 0.6;
	} else if (id < 2.5 || id > 4.5) {
		vec2 sp = vec2(abs(p.x) - 0.07, p.y + 0.22) * 0.47;
		float wing = 9.0;
		for (int i = 0; i < 7; i++) {
			float t = float(i) / 6.0;
			wing = min(wing, feather(sp, mix(1.25, -0.5, t), mix(0.26, 0.18, t) + 0.13 * sin(t * 3.14159), 0.034 + 0.012 * sin(t * 3.14159)));
		}
		wing = min(wing, length(sp / vec2(0.09, 0.07)));
		wh = 1.0 - smoothstep(0.86, 0.94, wing);
		em = 1.0 - smoothstep(0.025, 0.05, abs(length(p - vec2(0.0, 0.56)) - 0.13));
	} else if (id < 3.5) {
		vec2 f = p - vec2(0.0, -0.22);
		float hwf = f.y < 0.0 ? sqrt(max(0.16 - f.y * f.y, 0.0)) : 0.4 * pow(max(1.0 - f.y / 0.92, 0.0), 0.75);
		float fxf = abs(f.x - 0.08 * sin(f.y * 5.0) * step(0.0, f.y));
		em = 1.0 - smoothstep(hwf - 0.03, hwf, fxf);
		wh = (1.0 - smoothstep(hwf * 0.42 - 0.03, hwf * 0.42, fxf)) * step(-0.18, f.y) * step(f.y, 0.5);
	} else {
		wh = (1.0 - smoothstep(0.5, 0.53, length(p + vec2(0.1, 0.0)))) * smoothstep(0.42, 0.45, length(p - vec2(0.1, 0.1)));
		for (int i = 0; i < 3; i++) {
			vec2 sc = p - (i == 0 ? vec2(0.42, 0.42) : (i == 1 ? vec2(0.55, -0.08) : vec2(0.3, -0.5)));
			float lim = 0.16 * (0.36 + 0.64 * pow(abs(cos(atan(sc.y, sc.x) * 4.0)), 2.6));
			em = max(em, 1.0 - smoothstep(lim - 0.02, lim, length(sc)));
		}
	}
	return vec2(em, wh);
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec2 uv = UV;
	float sh = 1.0;
	float rough = 0.88;
	float metal = 0.0;
	float height = 0.0;
	vec3 emit = vec3(0.0);
	if (detail) {
		float n = vn(uv * 1.7) * 0.6 + vn(uv * 6.0) * 0.4;
		if (mode == 0) {
			sh = 0.9 + 0.14 * n;
			sh *= 0.97 + 0.03 * vn(uv * 23.0);
		} else if (mode == 1) {
			vec2 b = uv / vec2(0.44, 0.2);
			float row = floor(b.y);
			b.x += 0.5 * mod(row, 2.0);
			vec2 id = floor(b);
			vec2 f = fract(b);
			float e = min(min(f.x, 1.0 - f.x) * 0.44, min(f.y, 1.0 - f.y) * 0.2);
			float mortar = 1.0 - smoothstep(0.012, 0.024, e);
			vec3 bc = base * (0.8 + 0.32 * h21(id)) * (0.9 + 0.14 * n);
			bc *= 0.86 + 0.14 * smoothstep(0.02, 0.06, e);
			base = mix(bc, vec3(0.62, 0.6, 0.56), mortar * 0.85);
		} else if (mode == 23 && up_y > 0.5) {
			// the picture's own colours, leaning a little to the stone's (white tint: as it comes)
			vec3 t = texture(paving_tex, uv / 4.5).rgb;
			base = t * mix(vec3(1.0), base / max(dot(base, vec3(0.3333)), 0.05), 0.4);
			height = texture(paving_h, uv / 4.5).r * 0.006;
			rough = 0.85;
		} else if (mode == 2 || mode == 8 || mode == 23 || mode == 24) {
			// (Ted, Dec 14: "This texture ... is awful. It's a remnant from an old version that I hated": flat blocks
			// mottled by two big octaves of noise, in soft grey joints, on every STONE band and footing, every FLAG
			// floor and the sides and fronts of every PAVED step. Gone.) FLAG floors are the AI flagstones (the
			// doorsteps' and the paving block's), scaled to their own colour; everything else is sawn, dressed stone:
			// courses of stones of different lengths in fine joints, a small arris on every edge catching the light, a
			// fine tooled grain, each stone a shade of its own. No mottling. Far off the joints fade to their share.
			float pxs = max(fwidth(uv.x), fwidth(uv.y));
			if (mode == 8 && up_y > 0.5) {
				vec2 fu = uv / 3.6;
				vec3 t = texture(paving_tex, fu).rgb;
				vec3 avg = textureLod(paving_tex, vec2(0.5), 11.0).rgb;
				base = t * base / max(avg, vec3(0.02));
				height = texture(paving_h, fu).r * 0.006;
				rough = 0.8;
			} else {
				float ch = 0.3;   // a course
				float L = 0.8;    // a cell along it: one stone, or two
				float row = floor(uv.y / ch);
				if (mode == 24) {   // STEP: blocks one course high, each its riser and its tread in one (step() below; which step: COLOR.a)
					row = 0.0;
				}
				float x = uv.x / L + h21(vec2(row, 3.1)) * 3.0 + (mode == 24 ? floor((1.0 - COLOR.a) * 8.0 + 0.5) * 0.43 : 0.0);
				float cell = floor(x);
				float fx = fract(x);
				float cut = h21(vec2(cell, row) + 2.7) > 0.55 ? 0.35 + 0.3 * h21(vec2(cell, row) + 8.1) : 1.0;
				float sid = cell * 2.0 + step(cut, fx);
				float lx = (fx < cut ? fx : fx - cut) * L;
				float wx = (fx < cut ? cut : 1.0 - cut) * L;
				float fy = fract(uv.y / ch) * ch;
				float e = min(min(lx, wx - lx), mode == 24 ? 1.0 : min(fy, ch - fy));
				vec2 id = vec2(sid, row);
				if (abs(up_y) > 0.5 && mode != 24) {   // a top or an underside (a cap, a coping, a sill, a footing's top): one stone
					e = 1.0;
					id = floor(uv / 1.6);
				}
				float g = h21(id + 0.37);
				float g2 = h21(id + 5.1);
				vec3 sc = base * (0.9 + 0.16 * g) * mix(vec3(0.97, 0.99, 1.03), vec3(1.03, 1.0, 0.95), g2);
				float far = smoothstep(0.003, 0.015, pxs);
				float grain = mix(vn(uv * 38.0 + id * 3.7) * 0.5 + vn(uv * 95.0) * 0.5, 0.5, far);
				sc *= (0.94 + 0.12 * grain) * (0.97 + 0.06 * vn(uv * 2.2 + id * 1.9));
				float jw = 0.003;
				float fw = max(pxs, 0.0015) * 0.5;
				float face = mix(smoothstep(jw - fw, jw + fw, e), 0.93, smoothstep(0.02, 0.06, pxs));
				float arris = smoothstep(jw, jw + 0.012, e);
				base = mix(base * 0.55 + vec3(0.035), sc * (0.9 + 0.1 * arris), face);
				height = face * 0.002 + arris * 0.0015 + grain * 0.0004 * (1.0 - far);
				rough = 0.82;
			}
		} else if (mode == 3 || mode == 7) {
			vec2 p = mode == 3 ? uv : uv.yx;
			float w = mode == 3 ? 0.2 : 0.3;
			float row = floor(p.y / w);
			float len = 2.2;
			float x = p.x + h21(vec2(row, 7.0)) * len;
			float seg = floor(x / len);
			float fy = fract(p.y / w);
			float fx = fract(x / len);
			float gap = max(1.0 - smoothstep(0.0, 0.07, min(fy, 1.0 - fy)), 1.0 - smoothstep(0.0, 0.006, min(fx, 1.0 - fx)));
			// the shared wood grain (wood_grain.gd), each board starting somewhere of its own in it
			vec2 board = vec2(row, seg);
			vec3 wg = wood_grain(vec2(x + h21(board + 1.3) * 40.0, p.y + h21(board + 5.7) * 3.0), mode == 7 ? 0.8 : 0.45);
			vec3 pc = base * (0.86 + 0.2 * h21(board)) * wg.x;
			base = mix(pc, base * 0.35, gap * 0.8);
			rough = wg.z;
		} else if (mode == 4) {
			// (Ted, Nov 29: the shingles "clearly look like a flat sheet".) Slates lapped in courses: every one
			// a wedge, thick at its lower edge and tucked under the course above, which throws a shadow on
			// it; the lower edges uneven and chipped, no two slates quite one width or shade, a riven face,
			// lichen on a few. The light catches the steps (a bump: the roof is still two flat slabs).
			// Underneath and at its cut ends it is boards (it was slates on the ceiling too).
			if (abs(up_y) < 0.2) {
				// a cut end (the verge): one dark barge board, the grain along the slope. (It drew boards in
				// level rows there, which striped the sloping edge: Ted, Nov 29.)
				vec3 wgv = wood_grain(vec2(uv.y * 1.3 + abs(uv.x), abs(uv.x) * 0.8 - uv.y * 0.5), 0.5);
				base = vec3(0.17, 0.1, 0.055) * wgv.x;
				rough = 0.85;
			} else if (up_y < 0.25 && COLOR.a < 0.9) {
				// the thick lower edge of a course of slates (_slate_courses marks its slabs with alpha): stone,
				// in its own shadow. (It was drawn as the boards under the roof are: a brown stripe under every course.)
				base *= 0.42 * (0.8 + 0.4 * vn(vec2(uv.x * 30.0, uv.y * 60.0)));
				rough = 0.8;
			} else if (up_y < 0.25) {
				float rowb = floor(uv.y / 0.2);
				float fyb = fract(uv.y / 0.2);
				float gapb = 1.0 - smoothstep(0.0, 0.05, min(fyb, 1.0 - fyb));
				vec3 wgb = wood_grain(vec2(uv.x + h21(vec2(rowb, 2.0)) * 30.0, uv.y * 2.0), 0.5);
				base = vec3(0.19, 0.115, 0.06) * (0.85 + 0.3 * h21(vec2(rowb, 5.0))) * wgb.x;
				base = mix(base, base * 0.3, gapb * 0.8);
				rough = 0.85;
				height = -gapb * 0.004 * (1.0 - smoothstep(0.003, 0.012, max(fwidth(uv.x), fwidth(uv.y))));
			} else {
			vec2 cell = vec2(0.36, 0.3);
			vec2 b = uv / cell;
			float row = floor(b.y);
			b.x += 0.5 * mod(row, 2.0) + 0.24 * (h21(vec2(row, 1.7)) - 0.5);
			vec2 id = floor(b);
			vec2 f = fract(b);
			float hid = h21(id);
			float butt = 0.07 * h21(id + 3.0) + 0.05 * vn(vec2(uv.x * 34.0, row * 3.0));
			float gapx = 1.0 - smoothstep(0.0, 0.03, min(f.x, 1.0 - f.x));
			float under = 1.0 - smoothstep(butt - 0.02, butt, f.y);
			float shadow = smoothstep(0.78, 1.0, f.y) * 0.5 + under * 0.45;
			float riven = vn(vec2(uv.x * 55.0, uv.y * 8.0 + hid * 9.0));
			// (Ted, Nov 29: "a little 'grain' to the wide, flat area of each... shingle": the cleavage of the
			// stone, fine streaks running down each slate, no two alike)
			float grain = vn(vec2(uv.x * 170.0 + hid * 31.0, uv.y * 7.0 + hid * 5.0)) * 0.6 + vn(vec2(uv.x * 420.0, uv.y * 16.0 + hid * 3.0)) * 0.4;
			vec3 tc = base * (0.72 + 0.4 * hid) * (0.88 + 0.16 * n) * (0.94 + 0.1 * riven) * (0.84 + 0.32 * grain);
			tc = mix(tc, tc * vec3(0.78, 0.95, 0.74) + 0.02, step(0.88, h21(id + 9.0)) * smoothstep(0.4, 0.7, vn(uv * 5.0)) * 0.6);
			tc *= 1.0 - shadow;
			tc *= 1.0 + 0.22 * (1.0 - smoothstep(0.0, 0.06, f.y - butt)) * (1.0 - under);
			base = mix(tc, base * 0.3, gapx * 0.8 * (1.0 - under));
			height = (1.0 - under) * (0.016 * (1.0 - f.y) + 0.0025 * riven + 0.0022 * grain) - gapx * 0.006;
			rough = 0.7 + 0.18 * n;
			}
		} else if (mode == 13) {
			// the chapel's walls: coursed limestone. Courses of three heights, blocks of uneven length with
			// no two joints in line, soft worn faces, a warmer stone here and there, pale mortar set back
			float fb = fract(uv.y / 0.84) * 0.84;
			float rowi = floor(uv.y / 0.84) * 3.0;
			float y0 = 0.0;
			float rh = 0.34;
			if (fb > 0.56) {
				y0 = 0.56;
				rh = 0.28;
				rowi += 2.0;
			} else if (fb > 0.34) {
				y0 = 0.34;
				rh = 0.22;
				rowi += 1.0;
			}
			float fy = fb - y0;
			float hr = h21(vec2(rowi, 9.1));
			float bl = mix(0.45, 0.8, hr);
			float x = uv.x / bl + hr * 7.3;
			float id0 = floor(x);
			float cell = (x - id0 < h21(vec2(id0, rowi)) * 0.3) ? id0 - 1.0 : id0;
			float left = cell + h21(vec2(cell, rowi)) * 0.3;
			float right = cell + 1.0 + h21(vec2(cell + 1.0, rowi)) * 0.3;
			float e = min(min(x - left, right - x) * bl, min(fy, rh - fy));
			vec2 bid = vec2(cell, rowi);
			float hb = h21(bid + 2.7);
			float mortar = 1.0 - smoothstep(0.007, 0.018, e);
			vec3 sc = base * (0.8 + 0.3 * hb) * (0.88 + 0.2 * n);
			sc = mix(sc, sc * vec3(1.1, 0.98, 0.8), step(0.72, h21(bid + 5.0)) * 0.4);
			sc = mix(sc, sc * vec3(0.86, 0.9, 0.98), step(0.85, h21(bid + 15.0)) * 0.4);
			float pit = smoothstep(0.62, 0.85, vn(uv * 90.0)) * smoothstep(0.4, 0.6, vn(uv * 7.0 + 3.0));
			sc *= (0.9 + 0.1 * smoothstep(0.01, 0.07, e)) * (1.0 - 0.14 * pit);
			base = mix(sc, base * 0.6 + 0.05, mortar * 0.9);
			height = (1.0 - mortar) * (0.007 + 0.005 * hb) + n * 0.002 - pit * 0.0015;
			rough = 0.92;
		} else if (mode == 14) {
			// the chapel's floor: pale and dark marble tiles laid on the diagonal, polished, each veined its
			// own way, the path up the middle walked dull
			vec2 q = vec2(uv.x + uv.y, uv.x - uv.y) / 0.74;
			vec2 id = floor(q);
			vec2 f = fract(q);
			float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 0.52;
			// (Ted, Dec 13: "the church entryway floor flickers really badly" on the title, seen through the door at a
			// grazing angle from 20 m. The joints, the fine veins and at last the checker itself get far thinner than a
			// pixel there and shimmered as the camera drifted: each fades to its average as it does.)
			float px = max(length(fwidth(q)), 0.0001);   // (how many tiles one pixel spans)
			float joint = (1.0 - smoothstep(0.003, 0.009, e)) * clamp(0.025 / px - 0.25, 0.0, 1.0);
			float dk = mix(mod(id.x + id.y, 2.0), 0.5, smoothstep(0.2, 0.6, px));
			vec2 w = uv + h21(id) * 13.0;
			float vein = (1.0 - smoothstep(0.0, 0.06, abs(vn(w * 2.3 + vn(w * 5.0) * 0.9) - 0.5))) * clamp(0.12 / px - 0.3, 0.0, 1.0);
			float fine = (1.0 - smoothstep(0.0, 0.03, abs(vn(w * 7.0 + 11.0 + vn(w * 15.0) * 0.6) - 0.5))) * clamp(0.04 / px - 0.3, 0.0, 1.0);
			vec3 pale = base * (1.02 + 0.08 * vn(w * 3.0));
			vec3 dark = base * vec3(0.3, 0.28, 0.33) * (0.9 + 0.3 * vn(w * 3.0));
			vec3 tc = mix(pale, dark, dk);
			tc = mix(tc, mix(pale * vec3(0.72, 0.72, 0.78), dark * 2.6, dk), max(vein * 0.5, fine * 0.3));
			float worn = smoothstep(1.3, 0.2, abs(uv.x)) * (0.5 + 0.5 * vn(uv * 1.3));
			base = mix(tc, base * 0.3, joint);
			rough = mix(mix(0.2, 0.55, worn) + 0.1 * n, 0.9, joint);
			height = -joint * 0.003;
		} else if (mode == 15) {
			// dressed stone (the chapel's buttresses, plinth and bell tower): big squared blocks, rubbed smooth.
			// (Ted, Nov 29: every face was tooled in fine slanting strokes, and that was "hard to look at":
			// lines that close together shimmer as you move. Gone: a soft mottle and a few specks instead.)
			vec2 cell = vec2(0.86, 0.43);
			vec2 b = uv / cell;
			float row = floor(b.y);
			b.x += 0.5 * mod(row, 2.0) + 0.16 * (h21(vec2(row, 5.5)) - 0.5);
			vec2 id = floor(b);
			vec2 f = fract(b);
			float e = min(min(f.x, 1.0 - f.x) * cell.x, min(f.y, 1.0 - f.y) * cell.y);
			float joint = 1.0 - smoothstep(0.004, 0.011, e);
			float mott = vn(uv * 2.6 + h21(id) * 9.0) * 0.65 + vn(uv * 9.0) * 0.35;
			float speck = smoothstep(0.72, 0.9, vn(uv * 60.0)) * smoothstep(0.45, 0.6, vn(uv * 5.0 + 2.0));
			vec3 sc = base * (0.94 + 0.1 * h21(id)) * (0.93 + 0.1 * mott);
			sc *= 1.0 - 0.07 * speck;
			sc *= 0.94 + 0.06 * smoothstep(0.0, 0.05, e);
			base = mix(sc, base * 0.5, joint);
			height = (1.0 - joint) * 0.005 + mott * 0.0012 - speck * 0.0008;
			rough = 0.84;
		} else if (mode == 16) {
			// white marble, polished (the altar): soft grey clouds, grey veins and a few fine gold ones
			vec2 w = uv;
			float pw = max(fwidth(uv.x), fwidth(uv.y));   // (how much stone one pixel spans: a vein thinner than that fades out)
			float near = 1.0 - smoothstep(0.003, 0.014, pw);
			float v1 = 1.0 - smoothstep(0.0, 0.07, abs(vn(w * 3.1 + vn(w * 7.0) * 1.3) - 0.5));
			// (the veins come and go along their way: whole ones closed into rings, like the lines on a map)
			float come = vn(w * 1.3 + 23.0);
			v1 = mix(v1 * (0.3 + 0.7 * smoothstep(0.3, 0.6, come)), 0.15, smoothstep(0.02, 0.07, pw));
			float v2 = (1.0 - smoothstep(0.0, 0.05, abs(vn(w * 8.0 + 17.0 + vn(w * 19.0) * 0.9) - 0.5))) * near * smoothstep(0.62, 0.3, come);
			float v3 = (1.0 - smoothstep(0.0, 0.018, abs(vn(w * 5.0 + 41.0 + vn(w * 23.0) * 0.5) - 0.5))) * smoothstep(0.5, 0.7, vn(w * 1.7 + 9.0)) * near;
			base *= 0.9 + 0.12 * vn(w * 2.0) + 0.04 * vn(w * 30.0);
			base = mix(base, base * vec3(0.55, 0.57, 0.66), v1 * 0.7);
			base = mix(base, base * vec3(0.72, 0.72, 0.78), v2 * 0.45);
			base = mix(base, base * vec3(0.95, 0.72, 0.36), v3 * 0.7);
			rough = 0.16 + 0.1 * n;
			height = -(v1 * 0.0006 + v3 * 0.0004) * (1.0 - smoothstep(0.002, 0.008, pw));
		} else if (mode == 17) {
			// the altar's frontal (Ted, Nov 29: "something angelic and beautiful"): midnight-blue velvet
			// sewn with stars, a border of gold braid, and in the middle a pair of white wings spread either
			// side of a golden eight-pointed star in a rayed halo. Measured from the chapel's own middle (the altar stands
			// on it) and from a fixed height: the cloth is only ever hung there.
			vec2 p = vec2(uv.x, uv.y - 0.96);
			float ax = abs(p.x);
			vec3 velvet = vec3(0.012, 0.03, 0.2) * (0.75 + 0.5 * vn(uv * 60.0)) * (0.8 + 0.4 * vn(vec2(uv.x * 9.0, uv.y * 2.0)));
			vec3 gold = vec3(0.86, 0.6, 0.17) * (0.75 + 0.4 * (0.5 + 0.5 * sin((uv.x - uv.y) * 900.0)));
			vec3 silk = vec3(0.9, 0.9, 0.86) * (0.85 + 0.2 * (0.5 + 0.5 * sin((uv.x + uv.y) * 800.0)));
			float g = 0.0;      // gold thread
			float wsilk = 0.0;  // white silk
			// the field: a damask, as the hangings' (it was sewn with small stars that read as "x" marks)
			vec2 dmq = vec2(uv.x + uv.y, uv.x - uv.y) / 0.12;
			vec2 dmf = fract(dmq) - 0.5;
			velvet *= 1.0 + 0.5 * (1.0 - smoothstep(0.3, 0.36, length(dmf) * (1.0 + 0.4 * cos(atan(dmf.y, dmf.x) * 4.0))));
			// the braid down both sides (and along the top of the fall)
			float braid = (1.0 - smoothstep(0.012, 0.016, abs(ax - 0.69))) + (1.0 - smoothstep(0.003, 0.005, abs(ax - 0.655)));
			braid = max(braid, (1.0 - smoothstep(0.012, 0.016, abs(p.y - 0.39))) * step(ax, 0.7));
			float knots = step(0.5, fract((p.y + ax) * 40.0));
			g = max(g, braid * (0.7 + 0.3 * knots));
			// halo and rays
			vec2 c = p - vec2(0.0, 0.03);
			float r = length(c);
			float ang = atan(c.y, c.x);
			float halo = 1.0 - smoothstep(0.009, 0.013, abs(r - 0.15));
			float ray = (1.0 - smoothstep(0.1, 0.22, abs(fract(ang * 24.0 / 6.28318) - 0.5) * 2.0)) * step(0.17, r)
					* (1.0 - smoothstep(0.2, 0.25 + 0.035 * step(0.5, fract(ang * 12.0 / 6.28318 + 0.25)), r));
			// wings: seven feathers fanned from each shoulder, the long ones highest
			float wing = 9.0;
			vec2 sp = vec2(ax - 0.07, c.y + 0.02);
			for (int i = 0; i < 7; i++) {
				float t = float(i) / 6.0;
				float fa = mix(1.25, -0.5, t);
				float fl = mix(0.26, 0.18, t) + 0.13 * sin(t * 3.14159);
				wing = min(wing, feather(sp, fa, fl, 0.034 + 0.012 * sin(t * 3.14159)));
			}
			wing = min(wing, length(sp / vec2(0.09, 0.07)));
			float win = 1.0 - smoothstep(0.86, 0.94, wing);
			float wedge = (1.0 - smoothstep(0.94, 1.02, wing)) - win;
			velvet = mix(velvet, velvet * 0.4, (1.0 - smoothstep(0.17, 0.3, r)) * 0.6);
			g = max(g, max(halo, ray) * (1.0 - win));
			wsilk = win;
			g = max(g, wedge);
			// an eight-pointed star in the halo, over everything (it was a cross until Ted, Nov 29: "something
			// cooler and not so religion-specific")
			float lim = 0.118 * (0.34 + 0.66 * pow(abs(cos(ang * 4.0)), 2.6));
			float emb = 1.0 - smoothstep(lim - 0.004, lim, r);
			float rim = 1.0 - smoothstep(lim + 0.007, lim + 0.011, r);
			wsilk = max(wsilk * (1.0 - rim), 0.0);
			g = max(g * (1.0 - rim), emb);
			velvet = mix(velvet, vec3(0.01, 0.015, 0.09), rim * (1.0 - emb));
			base = mix(velvet, silk * (1.0 - 0.35 * smoothstep(0.5, 0.9, wing)), wsilk);
			base = mix(base, gold, clamp(g, 0.0, 1.0));
			metal = clamp(g, 0.0, 1.0) * 0.8;
			rough = mix(mix(0.95, 0.5, wsilk), 0.34, clamp(g, 0.0, 1.0));
			height = clamp(g, 0.0, 1.0) * 0.0012 + wsilk * 0.0008;
			emit = gold * clamp(g, 0.0, 1.0) * 0.05;
			// (Ted, Dec 2: every star should sparkle) a flash runs round its points, and its heart glints
			float tw = pow(0.5 + 0.5 * sin(TIME * 2.3 - ang * 4.0), 14.0) * smoothstep(0.35, 0.95, r / lim);
			float hrt = (1.0 - smoothstep(0.0, 0.03, r)) * pow(0.5 + 0.5 * sin(TIME * 3.7), 6.0);
			emit += vec3(1.0, 0.93, 0.72) * emb * (tw * 1.4 + hrt);
		} else if (mode == 18) {
			// blessed water (the chapel's font): the pool rippling out from where the stream falls into it,
			// and the stream itself, running down
			if (up_y > 0.7) {
				vec2 c = uv - vec2(-2.97, 4.85);
				float r = length(c);
				float rip = sin(r * 60.0 - TIME * 5.0) * exp(-r * 4.0) + 0.3 * sin(uv.x * 23.0 + TIME * 1.3) * sin(uv.y * 19.0 - TIME * 1.1);
				base = mix(vec3(0.1, 0.38, 0.62), vec3(0.7, 0.92, 1.0), clamp(0.45 + 0.4 * rip, 0.0, 1.0));
				emit = vec3(0.2, 0.5, 0.75) * max(0.3 + 0.25 * rip, 0.05);
				rough = 0.06;
				height = rip * 0.0015;
			} else {
				float fl = vn(vec2(uv.x * 40.0, uv.y * 7.0 + TIME * 6.0));
				base = mix(vec3(0.45, 0.78, 1.0), vec3(1.0), fl);
				emit = base * 0.45;
				rough = 0.1;
			}
		} else if (mode == 19) {
			// The sanctuary floor (Ted, Nov 29: "much more fancy, and angelic"): white marble inlaid with gold.
			// Before the altar a halo round an eight-pointed star on a disc of lapis, rays about it, a wing of
			// pearl and gold spread either side; a double gold line round the floor, a chain of gold lozenges
			// along the lower step. Measured from the chapel's own middle: it is only ever laid there.
			vec2 w = uv;
			float v1 = 1.0 - smoothstep(0.0, 0.07, abs(vn(w * 3.1 + vn(w * 7.0) * 1.3) - 0.5));
			float v2 = 1.0 - smoothstep(0.0, 0.03, abs(vn(w * 8.0 + 17.0 + vn(w * 19.0) * 0.9) - 0.5));
			base *= 0.92 + 0.1 * vn(w * 2.0);
			base = mix(base, base * vec3(0.6, 0.62, 0.7), v1 * 0.5);
			base = mix(base, base * vec3(0.95, 0.8, 0.5), v2 * 0.35);
			rough = 0.14 + 0.1 * n;
			if (up_y > 0.7) {
				float g = 0.0;
				float ax = abs(uv.x);
				vec3 gold = vec3(0.86, 0.6, 0.17) * (0.85 + 0.25 * vn(uv * 40.0));
				g = max(g, (1.0 - smoothstep(0.012, 0.016, abs(uv.y + 3.14))) * step(ax, 3.02));
				g = max(g, (1.0 - smoothstep(0.005, 0.008, abs(uv.y + 3.2))) * step(ax, 2.96));
				g = max(g, (1.0 - smoothstep(0.012, 0.016, abs(ax - 3.01))) * step(uv.y, -3.13));
				g = max(g, (1.0 - smoothstep(0.005, 0.008, abs(ax - 2.95))) * step(uv.y, -3.2));
				float lz = abs(fract(uv.x / 0.3) - 0.5) * 0.3 + abs(uv.y + 2.85);
				g = max(g, (1.0 - smoothstep(0.07, 0.075, lz)) * smoothstep(0.045, 0.05, lz) * step(-3.0, uv.y));
				vec2 p = vec2(uv.x, -(uv.y + 3.72));
				float r = length(p);
				float ang = atan(p.y, p.x);
				float ring = max(1.0 - smoothstep(0.014, 0.018, abs(r - 0.3)), 1.0 - smoothstep(0.004, 0.007, abs(r - 0.345)));
				float ray = (1.0 - smoothstep(0.12, 0.26, abs(fract(ang * 16.0 / 6.28318) - 0.5) * 2.0)) * step(0.365, r)
						* (1.0 - smoothstep(0.4, 0.42 + 0.04 * step(0.5, fract(ang * 8.0 / 6.28318 + 0.25)), r));
				float lap = 1.0 - smoothstep(0.283, 0.288, r);
				float lim = 0.25 * (0.34 + 0.66 * pow(abs(cos(ang * 4.0)), 2.6));
				float emb = 1.0 - smoothstep(lim - 0.005, lim, r);
				float wing = 9.0;
				vec2 sp = vec2(ax - 0.5, p.y + 0.02) / 1.6;
				for (int i = 0; i < 7; i++) {
					float t = float(i) / 6.0;
					float fa = mix(1.25, -0.5, t);
					float fl = mix(0.26, 0.18, t) + 0.13 * sin(t * 3.14159);
					wing = min(wing, feather(sp, fa, fl, 0.034 + 0.012 * sin(t * 3.14159)));
				}
				wing = min(wing, length(sp / vec2(0.09, 0.07)));
				float win = 1.0 - smoothstep(0.84, 0.9, wing);
				float wedge = (1.0 - smoothstep(0.96, 1.02, wing)) - win;
				base = mix(base, vec3(0.03, 0.08, 0.32) * (0.75 + 0.5 * vn(uv * 26.0)), lap);
				base = mix(base, vec3(0.62, 0.74, 0.92) * (0.85 + 0.25 * vn(uv * 50.0)), win * 0.85);
				g = max(g, max(max(ring, ray * (1.0 - win)), max(emb, wedge)));
				g = clamp(g, 0.0, 1.0);
				base = mix(base, gold, g);
				metal = g * 0.8;
				rough = mix(rough, 0.3, g);
				emit = gold * g * 0.06;
				float tw = pow(0.5 + 0.5 * sin(TIME * 2.1 - ang * 4.0), 14.0) * smoothstep(0.35, 0.95, r / lim);   // (it sparkles: Ted, Dec 2)
				float hrt = (1.0 - smoothstep(0.0, 0.05, r)) * pow(0.5 + 0.5 * sin(TIME * 3.3 + 1.0), 6.0);
				emit += vec3(1.0, 0.93, 0.72) * emb * (tw * 1.4 + hrt);
				height = -g * 0.0006;
			}
		} else if (mode == 20) {
			// Hangings (Ted, Nov 29: "the walls look really barren inside"): woven cloth in folds, a border of
			// gold braid, stars on the field, and a picture in gold thread and white silk. Three pictures: a
			// halo over spread wings, a sun in splendour, and (the tall banners behind the altar) a great
			// feather under a star and over a crescent moon. Which one, and where its middle is, comes from
			// where it hangs: they are only ever hung in the chapel.
			float aux = abs(uv.x);
			bool banner = base.g > base.b * 0.5;   // (the banners are the green ones: a side hanging and a banner overlap in where they hang)
			vec2 q = banner ? vec2(aux - 2.2, uv.y - 2.7) : vec2(aux - 1.75, uv.y - 2.125);
			vec2 hs = banner ? vec2(0.45, 1.2) : vec2(0.65, 0.925);
			float fold = 0.5 + 0.5 * sin(q.x * 21.0 + 0.6 * sin(uv.y * 2.3));
			vec3 cloth = base * (0.7 + 0.5 * vn(uv * 70.0)) * (0.72 + 0.36 * fold);
			vec3 gold = vec3(0.86, 0.6, 0.17) * (0.75 + 0.4 * (0.5 + 0.5 * sin((uv.x - uv.y) * 700.0)));
			vec3 silk = vec3(0.92, 0.91, 0.86) * (0.85 + 0.2 * (0.5 + 0.5 * sin((uv.x + uv.y) * 600.0)));
			float g = 0.0;
			float ws = 0.0;
			vec2 ed = hs - abs(q);
			float em = min(ed.x, ed.y);
			float braid = (1.0 - smoothstep(0.012, 0.016, abs(em - 0.05))) + (1.0 - smoothstep(0.003, 0.005, abs(em - 0.085)));
			g = max(g, braid * (0.7 + 0.3 * step(0.5, fract((q.x + q.y) * 34.0))));
			// (Ted, Nov 29: "weird 'x' marks all over both of them, making an otherwise nice-looking banner look
			// kinda ugly". They were small gold stars scattered at random. The field is a damask now: the cloth's
			// own colour, a shade lighter, woven in a regular diaper of quatrefoils.)
			vec2 dmq = vec2(q.x + q.y, q.x - q.y) / 0.15;
			vec2 dmf = fract(dmq) - 0.5;
			float dam = (1.0 - smoothstep(0.3, 0.36, length(dmf) * (1.0 + 0.4 * cos(atan(dmf.y, dmf.x) * 4.0)))) * step(0.13, em);
			cloth *= 1.0 + 0.3 * dam;
			if (banner) {
				float t = (q.y + 0.8) / 1.5;                  // 0 at the quill's end, 1 at the tip
				float tt = clamp(t, 0.0, 1.0);
				float x = q.x - 0.05 * sin((q.y + 0.2) * 2.2);
				float wv = 0.2 * smoothstep(0.1, 0.3, tt) * sqrt(max(0.0, 1.0 - pow(max(0.0, (tt - 0.45) / 0.55), 2.4))) * (x > 0.0 ? 1.0 : 0.72);
				float barb = q.y - abs(x) * 1.3;
				float inside = smoothstep(0.0, 0.012, wv + 0.008 * sin(barb * 150.0) - abs(x)) * step(0.0, t) * step(t, 1.0);
				float shaft = (1.0 - smoothstep(0.006, 0.01 + 0.01 * (1.0 - tt), abs(x))) * step(-0.02, t) * step(t, 0.99);
				ws = inside * (0.82 + 0.18 * sin(barb * 190.0));
				g = max(g * (1.0 - inside), shaft);
				g = max(g, inside * smoothstep(0.78, 1.0, abs(x) / max(wv, 0.001)) * 0.9);
				vec2 sc2 = q - vec2(0.0, 0.93);
				float sr = length(sc2) / (0.12 * (0.36 + 0.64 * pow(abs(cos(atan(sc2.y, sc2.x) * 4.0)), 2.6)));
				g = max(g, 1.0 - smoothstep(0.92, 1.0, sr));
				vec2 mc = q - vec2(0.0, -0.97);
				g = max(g, (1.0 - smoothstep(0.1, 0.106, length(mc))) * smoothstep(0.086, 0.092, length(mc - vec2(0.045, 0.03))));
			} else if (uv.x > 0.0) {
				vec2 c = (q - vec2(0.0, 0.06)) / 1.2;
				float r = length(c);
				float ang = atan(c.y, c.x);
				float halo = 1.0 - smoothstep(0.009, 0.013, abs(r - 0.15));
				float ray = (1.0 - smoothstep(0.1, 0.22, abs(fract(ang * 24.0 / 6.28318) - 0.5) * 2.0)) * step(0.17, r)
						* (1.0 - smoothstep(0.2, 0.25 + 0.035 * step(0.5, fract(ang * 12.0 / 6.28318 + 0.25)), r));
				float wing = 9.0;
				vec2 sp = vec2(abs(c.x) - 0.07, c.y + 0.02);
				for (int i = 0; i < 7; i++) {
					float t = float(i) / 6.0;
					float fa = mix(1.25, -0.5, t);
					float fl = mix(0.26, 0.18, t) + 0.13 * sin(t * 3.14159);
					wing = min(wing, feather(sp, fa, fl, 0.034 + 0.012 * sin(t * 3.14159)));
				}
				wing = min(wing, length(sp / vec2(0.09, 0.07)));
				float win = 1.0 - smoothstep(0.86, 0.94, wing);
				float wedge = (1.0 - smoothstep(0.94, 1.02, wing)) - win;
				float lim = 0.118 * (0.34 + 0.66 * pow(abs(cos(ang * 4.0)), 2.6));
				float emb = 1.0 - smoothstep(lim - 0.004, lim, r);
				g = max(g * (1.0 - win), max(halo, ray) * (1.0 - win));
				ws = win * (1.0 - 0.35 * smoothstep(0.5, 0.9, wing)) * (1.0 - emb);
				g = max(g, max(wedge, emb));
			} else {
				vec2 c = q - vec2(0.0, 0.06);
				float r = length(c);
				float ang = atan(c.y, c.x);
				float disc = 1.0 - smoothstep(0.15, 0.156, r);
				float band = (1.0 - smoothstep(0.012, 0.016, abs(r - 0.09))) * 0.9;
				float ring2 = 1.0 - smoothstep(0.008, 0.012, abs(r - 0.195));
				float longr = step(0.5, fract(ang * 8.0 / 6.28318));
				float reach = mix(0.36, 0.52, longr);
				float ray = step(abs(fract(ang * 16.0 / 6.28318) - 0.5) * 2.0, 0.6 * (1.0 - (r - 0.215) / (reach - 0.215))) * step(0.215, r) * step(r, reach);
				ws = band;
				g = max(g * (1.0 - disc), max(max(disc * (1.0 - band), ring2), ray));
			}
			if (!banner) {
				// (Ted, Nov 30: the hangings "looked better with some kind of 'writing' on them... a few holy runes
				// above and below the central images on the blue and purple hanging banners only": a line of five
				// over the picture and five under it, in gold thread, each one a made sign, none scattered)
				float row = q.y > 0.0 ? 0.715 : -0.715;
				float kx = floor(q.x / 0.19 + 2.5);
				if (kx >= 0.0 && kx <= 4.0 && abs(q.y - row) < 0.075) {
					vec2 rp = vec2(q.x - (kx - 2.0) * 0.19, q.y - row) / 0.13;
					float rid = mod(kx + (q.y > 0.0 ? 0.0 : 3.0) + (uv.x > 0.0 ? 0.0 : 1.0), 6.0);
					g = max(g, 1.0 - smoothstep(0.035, 0.06, holy_rune(rp, rid)));
				}
			}
			g = clamp(g, 0.0, 1.0);
			base = mix(cloth, silk, clamp(ws, 0.0, 1.0));
			base = mix(base, gold, g);
			metal = g * 0.8;
			// (Ted, Dec 1: "can we make the golden colors of the hanging banners a bit shiny?" Gold thread:
			// smoother, it catches the light along the folds as you pass, and single threads glint.)
			vec3 vdir = normalize(VIEW);
			float sheen = pow(clamp(0.5 + 0.5 * sin(q.x * 21.0 + 0.6 * sin(uv.y * 2.3) + vdir.x * 5.0 + vdir.y * 3.0), 0.0, 1.0), 4.0);
			float glint = smoothstep(0.8, 0.98, vn(uv * 240.0 + vdir.xy * 14.0));
			rough = mix(mix(0.95, 0.5, clamp(ws, 0.0, 1.0)), 0.2, g);
			height = g * 0.0012 + ws * 0.0008 + fold * 0.003;
			emit = gold * g * (0.1 + 0.45 * sheen) + vec3(1.0, 0.92, 0.7) * g * glint * 0.9;
		} else if (mode == 22) {
			// carved limestone: the chapel's window frames, corbels, string courses and weathering stones.
			// (Ted, Nov 30: they were plain flat colour, "completely lacking the degree of texture that the
			// rest of the building has".) The walls' own stone, cut smooth: a soft mottle, warmer and cooler
			// patches, fine pits, a faint bed line now and then, a little worn at random.
			float mott = vn(uv * 3.1) * 0.6 + vn(uv * 11.0) * 0.4;
			float pit = smoothstep(0.62, 0.85, vn(uv * 90.0)) * smoothstep(0.4, 0.6, vn(uv * 7.0 + 3.0));
			float bed = (1.0 - smoothstep(0.0, 0.03, abs(vn(vec2(uv.x * 1.3, uv.y * 9.0)) - 0.5))) * smoothstep(0.5, 0.7, vn(uv * 2.0 + 9.0));
			float chis = vn(vec2(uv.x * 26.0 + uv.y * 9.0, uv.y * 30.0 - uv.x * 7.0));
			float speck = smoothstep(0.55, 0.8, vn(uv * 46.0 + 5.0));
			base *= (0.76 + 0.3 * mott) * (1.0 - 0.2 * pit) * (1.0 - 0.16 * bed) * (0.93 + 0.1 * chis) * (1.0 - 0.12 * speck);
			base = mix(base, base * vec3(1.08, 0.98, 0.84), smoothstep(0.55, 0.8, vn(uv * 1.7 + 4.0)) * 0.45);
			base = mix(base, base * vec3(0.88, 0.92, 0.98), smoothstep(0.6, 0.85, vn(uv * 2.3 + 17.0)) * 0.4);
			height = mott * 0.004 + chis * 0.0015 - pit * 0.0026 - bed * 0.002 - speck * 0.0012 + n * 0.001;
			rough = 0.9;
		} else if (mode == 9) {
			// old timber (the ruin's beams, Ted, Nov 26): the shared grain, aged (uv.x runs along the grain,
			// and each beam's uv starts at its own offset: Bld.grain_off)
			// (Ted, Nov 26: frames and beams all get the grain. Painted ones, the white and pale trims, show it
			// only faintly through the paint, and the paint is smoother)
			float lum = dot(base, vec3(0.3, 0.59, 0.11));
			float paint = smoothstep(0.35, 0.55, lum);
			vec3 wg = wood_grain(uv, mix(1.0, 0.3, paint));
			sh = mix(wg.x, 1.0 + (wg.x - 1.0) * 0.3, paint);
			rough = mix(wg.z, 0.6, paint);
		} else if (mode == 10) {
			// wrought iron (gates): hammered, a little rusty in the hollows
			sh = 0.82 + 0.26 * n;
			base = mix(base, vec3(0.32, 0.17, 0.09), smoothstep(0.62, 0.85, vn(uv * 9.0)) * 0.35);
			rough = 0.5 + 0.2 * n;
			metal = 0.55;
		} else if (mode == 12) {
			// Stained glass (the chapel). It was diamonds of jewel colours picked at random (Ted, Nov 29: "kinda
			// boring and just random. Can we do anything more detailed/fun?"). Each window is a designed light
			// now: a border of ruby, sapphire and gold blocks, a field of pale quarries each painted with a
			// little gold flower, a great roundel with an emblem of its own (a star, a sun, wings, a flame, a
			// moon), a quatrefoil under it and a rosette in the head. The round window is a rose: a star, eight
			// petals, sixteen roundels. Vertex colour says which (see _glass_arch); blue = a shard.
			vec3 ruby = vec3(0.72, 0.05, 0.08);
			vec3 sapph = vec3(0.05, 0.15, 0.7);
			vec3 gold = vec3(0.98, 0.7, 0.13);
			vec3 emer = vec3(0.07, 0.5, 0.22);
			vec3 amet = vec3(0.46, 0.14, 0.62);
			vec3 pearl = vec3(0.86, 0.88, 0.8);
			vec3 sky = vec3(0.3, 0.58, 0.88);
			vec3 gl = pearl;
			float ld = 0.0;
			if (COLOR.g > 0.4) {
				vec2 p = (uv - vec2(0.0, 5.6)) / 0.47;
				float rr = length(p);
				float ang = atan(p.y, p.x);
				float k8 = ang * 8.0 / 6.28318;
				float fa = abs(fract(k8) - 0.5) * 2.0;
				float odd = mod(floor(k8), 2.0);
				if (rr < 0.2) {
					float lim = 0.17 * (0.4 + 0.6 * pow(abs(cos(ang * 4.0)), 2.6));
					gl = rr < lim ? gold : ruby;
					ld = 1.0 - smoothstep(0.006, 0.016, abs(rr - lim));
				} else if (rr < 0.74) {
					float t = (rr - 0.2) / 0.54;
					float inp = 0.84 * sin(t * 3.14159) * (0.5 + 0.5 * t) - fa;
					gl = inp > 0.0 ? mix(sapph, ruby, odd) : pearl * vec3(0.88, 0.95, 1.0);
					ld = 1.0 - smoothstep(0.03, 0.08, abs(inp));
					float sd = length(vec2(rr - 0.5, fa * rr * 0.39));
					gl = sd < 0.05 ? gold : gl;
					ld = max(ld, 1.0 - smoothstep(0.006, 0.016, abs(sd - 0.05)));
					ld = max(ld, smoothstep(0.9, 0.97, fa));
				} else {
					float k16 = ang * 16.0 / 6.28318;
					float dr = length(vec2(rr - 0.87, (fract(k16) - 0.5) * rr * 0.3927));
					gl = dr < 0.085 ? mix(gold, emer, mod(floor(k16), 2.0)) : amet;
					ld = 1.0 - smoothstep(0.008, 0.018, abs(dr - 0.085));
				}
				ld = max(ld, 1.0 - smoothstep(0.008, 0.018, abs(rr - 0.2)));
				ld = max(ld, 1.0 - smoothstep(0.008, 0.018, abs(rr - 0.74)));
			} else {
				// (a shard left in a broken window, blue, is a piece of the same design: its window's sill is lower)
				bool east = COLOR.g > 0.15;
				float r = east ? 0.9 : 0.45;
				float bot = east ? 1.45 : (COLOR.b > 0.5 ? 0.75 : 1.4);
				float spr = east ? 3.15 : 2.95;
				float cx = east ? 0.0 : floor(uv.x / 3.5 + 0.5) * 3.5;
				float id = floor(COLOR.r * 8.0 + 0.5);
				vec2 q = vec2(uv.x - cx, uv.y);
				float yy = max(q.y - spr, 0.0);
				float edge = min(r - length(vec2(q.x, yy)), q.y - bot);
				float bw = east ? 0.085 : 0.065;
				if (edge < bw) {
					float along = q.y;
					if (yy > 0.0) {
						along = spr + atan(yy, abs(q.x)) * r;
					} else if (q.y - bot < r - abs(q.x)) {
						along = q.x + 10.0;
					}
					float cell = along / 0.1;
					float m3 = mod(floor(cell), 3.0);
					gl = m3 < 0.5 ? ruby : (m3 < 1.5 ? sapph : gold);
					ld = 1.0 - smoothstep(0.04, 0.1, min(fract(cell), 1.0 - fract(cell)));
				} else if (edge < bw + 0.028) {
					gl = pearl;
				} else {
					vec2 dq = vec2(q.x + q.y, q.x - q.y) / 0.14;
					vec2 df = fract(dq);
					float hq = h21(floor(dq) + 3.7);
					gl = mix(vec3(0.16, 0.42, 0.9), vec3(0.06, 0.2, 0.68), hq);   // (a blue field, a pale quarry here and there)
					gl = mix(gl, pearl, step(0.86, hq));
					ld = 1.0 - smoothstep(0.02, 0.055, min(min(df.x, 1.0 - df.x), min(df.y, 1.0 - df.y)));
					vec2 dc = df - 0.5;
					float fl = 1.0 - smoothstep(0.12, 0.16, length(dc) * (1.0 + 0.45 * cos(atan(dc.y, dc.x) * 4.0)));
					gl = mix(gl, gold, fl * 0.85);
				}
				ld = max(ld, 1.0 - smoothstep(0.005, 0.012, abs(edge - bw)));
				ld = max(ld, 1.0 - smoothstep(0.004, 0.01, abs(edge - bw - 0.028)));
				// the great roundel and its emblem
				vec2 p = (q - vec2(0.0, bot + (spr - bot) * 0.6)) / (r * 0.6);
				float rr = length(p);
				float ang = atan(p.y, p.x);
				if (east) {
					// The east window (Ted, Dec 1: it matched one of the side windows: "a little bigger and a little
					// unique"): a seraph with six wings in a pointed oval of light, long rays of gold all round it,
					// and in the four corners the emblems of the other windows.
					vec2 e = q - vec2(0.0, 2.72);
					float el = length(e);
					float ea = atan(e.y, e.x);
					float ves = 0.827 - length(vec2(abs(e.x) + 0.407, e.y));
					if (edge > bw + 0.028) {
						float rk = ea * 28.0 / 6.28318;
						float ray = abs(fract(rk) - 0.5) * 2.0;
						float reach = mod(floor(rk), 2.0) < 0.5 ? 0.62 : 0.36;
						float rin = 0.8 * (1.0 + ves / reach) - ray;
						if (ves < 0.0 && rin > 0.0) {
							gl = mix(gold, vec3(1.0, 0.86, 0.45), clamp(1.0 + ves / reach, 0.0, 1.0));
							ld = 1.0 - smoothstep(0.02, 0.1, rin);
						} else if (ves < 0.0) {
							ld = max(ld, 1.0 - smoothstep(0.0, 0.06, -rin));
						}
					}
					if (ves > 0.0) {
						ld = 0.0;
						if (ves < 0.055) {
							float kb = e.y / 0.075 + (e.x > 0.0 ? 0.5 : 0.0);
							gl = mod(floor(kb), 2.0) < 0.5 ? ruby : pearl;
							ld = 1.0 - smoothstep(0.06, 0.14, min(fract(kb), 1.0 - fract(kb)));
						} else {
							gl = mix(vec3(0.3, 0.08, 0.5), vec3(0.06, 0.1, 0.55), smoothstep(0.05, 0.6, el)) * (0.8 + 0.35 * vn(e * 22.0));
							vec2 sp = vec2(abs(e.x) - 0.03, e.y);
							float w1 = 9.0;
							float w2 = 9.0;
							float w3 = 9.0;
							for (int i = 0; i < 5; i++) {
								float t = float(i) / 4.0;
								w1 = min(w1, feather(sp - vec2(0.0, 0.06), mix(1.42, 0.8, t), mix(0.4, 0.26, t), 0.034));
								w2 = min(w2, feather(sp, mix(0.5, -0.35, t), 0.24 + 0.06 * sin(t * 3.14159), 0.034));
								w3 = min(w3, feather(sp + vec2(0.0, 0.06), mix(-0.95, -1.45, t), mix(0.24, 0.42, t), 0.034));
							}
							float wing = min(w2, min(w1, w3));
							vec3 wc = w2 <= min(w1, w3) ? pearl : (w1 < w3 ? vec3(0.95, 0.8, 0.45) : vec3(0.95, 0.62, 0.5));
							gl = mix(gl, wc, 1.0 - smoothstep(0.88, 0.96, wing));
							ld = max(ld, 1.0 - smoothstep(0.03, 0.1, abs(wing - 0.96)));
							// its heart: a star; over it a halo
							float lim = 0.115 * (0.45 + 0.55 * pow(abs(cos(ea * 4.0)), 2.2));
							if (el < 0.125) { gl = el < lim ? vec3(1.0, 0.9, 0.5) : ruby; }
							ld = max(ld, 1.0 - smoothstep(0.004, 0.01, abs(el - 0.125)));
							if (el < 0.125) { ld = 1.0 - smoothstep(0.003, 0.009, abs(el - lim)); }
							float hl = abs(length((e - vec2(0.0, 0.5)) * vec2(1.0, 1.5)) - 0.085);
							if (hl < 0.026) { gl = gold; ld = smoothstep(0.016, 0.026, hl); }
						}
						ld = max(ld, 1.0 - smoothstep(0.005, 0.012, abs(ves - 0.055)));
					}
					ld = max(ld, 1.0 - smoothstep(0.005, 0.013, abs(ves)));
					for (int i = 0; i < 4; i++) {
						vec2 c = vec2(i == 0 || i == 2 ? -1.0 : 1.0, 0.0) * (i < 2 ? 0.58 : 0.52) + vec2(0.0, i < 2 ? 1.87 : 3.36);
						vec2 p4 = (q - c) / 0.17;
						float r4 = length(p4);
						if (r4 < 1.0) {
							vec2 ew = emblem(p4 / 0.8, i == 0 ? 0.0 : (i == 1 ? 1.0 : (i == 2 ? 4.0 : 3.0)));
							gl = i == 0 || i == 3 ? emer * 0.8 : ruby;
							gl = mix(mix(gl, gold, ew.x), pearl, ew.y);
							if (r4 > 0.82) { gl = gold; }
							ld = max(1.0 - smoothstep(0.02, 0.06, abs(r4 - 0.82)), 1.0 - smoothstep(0.02, 0.07, 1.0 - r4));
						}
					}
				} else if (rr < 1.0) {
					ld = 0.0;
					if (rr > 0.84) {
						float kb = ang * 20.0 / 6.28318;
						gl = mod(floor(kb), 2.0) < 0.5 ? gold : pearl;
						ld = 1.0 - smoothstep(0.06, 0.16, min(fract(kb), 1.0 - fract(kb)));
					} else {
						gl = (mod(id, 3.0) < 0.5 ? ruby : (mod(id, 3.0) < 1.5 ? amet * 0.7 : emer * 0.8)) * (0.8 + 0.3 * vn(p * 9.0));
						vec2 ew = emblem(p, id);
						float em = ew.x;
						float wh = ew.y;
						gl = mix(gl, gold, em);
						gl = mix(gl, pearl, wh);
					}
					ld = max(ld, 1.0 - smoothstep(0.012, 0.03, abs(rr - 0.84)));
					ld = max(ld, 1.0 - smoothstep(0.012, 0.03, 1.0 - rr));
				}
				// a quatrefoil under it
				vec2 p2 = (q - vec2(0.0, bot + 0.3)) / 0.16;
				float qd = min(min(min(length(p2 - vec2(0.45, 0.0)), length(p2 + vec2(0.45, 0.0))), min(length(p2 - vec2(0.0, 0.45)), length(p2 + vec2(0.0, 0.45)))) - 0.55, length(p2) - 0.45);
				if (qd < 0.0) {
					gl = length(p2) < 0.3 ? gold : emer;
					ld = max(1.0 - smoothstep(0.03, 0.09, -qd), 1.0 - smoothstep(0.02, 0.06, abs(length(p2) - 0.3)));
				}
				// a rosette in the head
				vec2 p3 = east ? (q - vec2(0.0, 3.69)) / 0.17 : (q - vec2(0.0, spr + r * 0.22)) / (r * 0.3);
				float r3 = length(p3);
				if (r3 < 1.0) {
					float pet = 0.35 + 0.5 * (0.5 + 0.5 * cos(atan(p3.y, p3.x) * 6.0));
					gl = r3 < 0.26 ? gold : (r3 < pet ? amet : pearl);
					ld = max(1.0 - smoothstep(0.03, 0.1, 1.0 - r3), 1.0 - smoothstep(0.03, 0.08, abs(r3 - pet)));
				}
			}
			// (pot glass: streaky, no two pieces one depth of colour)
			gl *= 0.72 + 0.5 * vn(uv * 15.0) * (0.7 + 0.3 * vn(vec2(uv.x * 3.0, uv.y * 40.0)));
			base = mix(gl, vec3(0.04, 0.04, 0.05), ld);
			emit = gl * (0.35 + 0.65 * max(gl.r, max(gl.g, gl.b))) * (1.0 - ld) * 0.6;
			rough = mix(0.12, 0.75, ld);
			height = ld * 0.0015;
		} else if (mode == 6) {
			float s = vn(vec2(uv.x * 3.0, uv.y * 40.0)) * 0.6 + vn(vec2(uv.x * 9.0 + 4.0, uv.y * 70.0)) * 0.4;
			sh = 0.68 + 0.45 * s;
			rough = 1.0;
		} else {
			sh = 0.95 + 0.08 * n;
			rough = 0.7;
		}
	}
	if (!detail && mode == 12) {   // (Low: plain coloured glass)
		base = vec3(0.22, 0.2, 0.45);
		emit = base * 0.5;
	}
	if (mode == 21) {   // something that shines of itself: a candle's flame, a relic's star (it breathes)
		rough = 0.3;
		emit = base * (2.0 + 0.4 * sin(TIME * 1.7 + uv.y * 3.0));
	}
	if (mode == 11) {   // polished gold (not a full mirror: under a plain sky that went black; and a little of
		metal = 0.55;   // its own light, so gilding reads as gold indoors)
		rough = 0.28;
		emit = base * 0.07;
	}
	ALBEDO = base * sh;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	METALLIC = metal;
	EMISSION = emit;
	// (every pixel takes its slopes, the flat ones too: taken only where the height was not 0 they were rubbish along
	// the edge of every line, which broke up into dashes. So never move these four into the branch.)
	float hgx = dFdx(height);
	float hgy = dFdy(height);
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	if (detail && (hgx != 0.0 || hgy != 0.0)) {
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (hgx * r1 + hgy * r2);
		vec3 bent = abs(det) * NORMAL - grad;
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
}
"""

static var _shader: Shader
static var _mats := {}
static var _cache := {}


# ---------------------------------------------------------------- public API

# The building scripts are read when something of theirs is first asked for (Dec 25: all 70 of them, with what they need, were a good
# third of the wait before the menu). So the start, and a map being read, must not go asking each of them in turn whether a
# kind is theirs: building_owners.gd says so (tools/make_building_owners.gd writes it). A kind it doesn't know yet is found the long way.
const Owners = preload("res://scripts/building_owners.gd")
const MUSIC_PAINT := 303         # (music_store.gd's PAINT and PAINT_CLEAN, for Bld below: the test checks them)
const MUSIC_PAINT_CLEAN := 307
const PARTS := ["RoadSigns", "Curbs", "Hooks", "RoofSolids", "Plants", "SmallThings", "Waterfall", "Playground", "Rides",
	"Disco", "DanceFloor", "LogCabin", "SandPile", "PowerTriggers", "AshStone", "WinterPieces", "NeonSigns", "WetStreet",
	"LogLodge", "DayPieces", "SnowCaps", "UndercroftPieces", "AcreHeights", "WellDonePieces", "MuseumPieces", "FunfairPieces", "OfficePieces", "HaloWorksPieces", "ChoirPieces", "LostPieces", "Blankets", "Stickers", "AcrePieces", "Trees", "SwingOak", "HolyLights",
	"ChapelBell", "DemonDen", "ChapelButtress", "ChapelDress", "RuinHouse", "MusicStore", "Bakery", "Classroom", "DemonSchool",
	"DemonStore", "HouseKit", "HouseShop", "HouseCottage", "Finish2B9", "Finish2B12", "Finish2B12s", "HouseTownhouse", "HouseBarn",
	"Tavern", "ComputerShop", "WaysideShrine", "PawnShop", "BrimstoneForge", "CloudHouses", "Laundromat", "CrookedCrypt", "Cloister",
	"PearlyCheckpoint", "HellGate", "Lighthouse", "Darkhouse", "HaloCafe", "ButcherShop", "GallowsStocks", "Outhouse", "Hoops",
	"VolleyNet", "NetCourts", "NetGear", "HotTub", "Firepit", "BoneBridge", "SwampPieces", "TreeOfLife", "HolyHouses", "BuildingLooks", "SkyPieces"]   # (every script read when first asked for: main._read_editor)
static var use_owners := true   # (tests/test_building_owners.gd compares the two ways)


# Is this kind made by that script ("DayPieces"...)?
static func is_of(kind: String, part: String) -> bool:
	if use_owners and Owners.OF.has(kind):
		return Owners.OF[kind] == part
	return _part(part).KINDS.has(kind) if part != "DayPieces" else DayPieces.has(kind)


static func _part(part: String) -> GDScript:
	return (load("res://scripts/hollow_buildings.gd") as GDScript).get(part)


# How many looks a kind has, for the check of a map (map_data.gd `clean`): from the table, so that a map can be read without the scripts that build its pieces (Dec 31: 98 of them,
# 2.5 s of everybody's first start with a new version). A plant with no colors of its own: 0. A kind nobody asks about here: -1.
const COUNTS_LOOKS := ["DayPieces", "WellDonePieces", "MuseumPieces", "FunfairPieces", "OfficePieces", "HaloWorksPieces", "ChoirPieces", "LostPieces", "Blankets"]

static func count_looks(kind: String) -> int:
	if use_owners and Owners.LOOKS.has(kind):
		return Owners.LOOKS[kind]
	if kind in PLANTS:
		return look_names(kind).size() if Plants.FloraGarden.FlowerColors.has(kind) else 0
	if is_of(kind, "Outhouse"):
		return Outhouse.LOOKS.size()
	for part: String in COUNTS_LOOKS:
		if is_of(kind, part):
			return _part(part).looks(kind).size()
	return -1


# Two more things that check has to know, here for the same reason: what a map's "fire" may say (firepit.gd FIRES), and what its "sign" may hold (house_shop.gd
# clean_sign). tests/test_building_owners.gd holds them against those.
const PIT_FIRES := ["", "out", "dusk"]
const SHOP_SIGN_MAX := 24

static func clean_shop_sign(s: String) -> String:
	var out := ""
	for ch in s.substr(0, 200):      # (no more of it is looked at)
		var c := ch.unicode_at(0)
		if c >= 32 and c != 127 and not ch in ["\\", "{", "}", "|"]:
			out += ch
	return out.strip_edges().substr(0, SHOP_SIGN_MAX)


# (as _other; null: built here)
static func _other_size(kind: String) -> Variant:
	if kind in PowerTriggers.KINDS:   # (powerables)
		return PowerTriggers.size(kind)
	if kind in PLANTS:
		return Plants.size(kind)
	if kind in SmallThings.KINDS:
		return SmallThings.size(kind)
	if kind in HOLY_LIGHTS:
		return HolyLights.size(kind)
	if kind in WaysideShrine.KINDS:
		return WaysideShrine.size(kind)
	if kind in CLOUD_HOUSES:
		return CloudHouses.size(kind)
	if kind in HolyHouses.KINDS:
		return HolyHouses.size(kind)
	if kind in PearlyCheckpoint.KINDS:
		return PearlyCheckpoint.size(kind)
	if kind in HellGate.KINDS:
		return HellGate.size(kind)
	if kind in GallowsStocks.KINDS:
		return GallowsStocks.size(kind)
	if Hoops.has(kind):
		return Hoops.size(kind)
	if VolleyNet.has(kind):
		return VolleyNet.size(kind)
	if NetCourts.has(kind):
		return NetCourts.size(kind)
	if NetGear.has(kind):
		return NetGear.size(kind)
	if HotTub.has(kind):
		return HotTub.size(kind)
	if Firepit.has(kind):
		return Firepit.size(kind)
	if Outhouse.has(kind):
		return Outhouse.size(kind)
	if kind in BoneBridge.KINDS:
		return BoneBridge.size(kind)
	if SwampPieces.has(kind):
		return SwampPieces.size(kind)
	if kind in TreeOfLife.KINDS:
		return TreeOfLife.size(kind)
	if kind in SwingOak.KINDS:
		return SwingOak.size(kind)
	if kind in TREES:
		return Trees.size(kind)
	if kind in SIGNS:
		return RoadSigns.size(kind)
	if kind in CURBS:
		return Curbs.size(kind)
	if kind in HOOKS:
		return Hooks.size(kind)
	if kind in WATERFALLS:
		return Waterfall.size(kind)
	if kind in PLAYGROUND:
		return Playground.size(kind)
	if kind in RIDES:
		return Rides.size(kind)
	if kind in PARTY:
		return DanceFloor.size() if kind == "dance_floor" else Disco.size(kind)
	if kind in LOGS:
		return LogCabin.size(kind)
	if kind in SANDPILES:
		return SandPile.size(kind)
	if kind in AshStone.KINDS:
		return AshStone.size(kind)
	if AcrePieces.has(kind):
		return AcrePieces.size(kind)
	if WinterPieces.has(kind):
		return WinterPieces.size(kind)
	if DayPieces.has(kind):
		return DayPieces.size(kind)
	if NeonSigns.has(kind):
		return NeonSigns.size(kind)
	if WetStreet.has(kind):
		return WetStreet.size(kind)
	if UndercroftPieces.has(kind):
		return UndercroftPieces.size(kind)
	if AcreHeights.has(kind):
		return AcreHeights.size(kind)
	if WellDonePieces.has(kind):
		return WellDonePieces.size(kind)
	if MuseumPieces.has(kind):
		return MuseumPieces.size(kind)
	if FunfairPieces.has(kind):
		return FunfairPieces.size(kind)
	if OfficePieces.has(kind):
		return OfficePieces.size(kind)
	if HaloWorksPieces.has(kind):
		return HaloWorksPieces.size(kind)
	if ChoirPieces.has(kind):
		return ChoirPieces.size(kind)
	if LostPieces.has(kind):
		return LostPieces.size(kind)
	if SkyPieces.has(kind):
		return SkyPieces.size(kind)
	if Blankets.has(kind):
		return Blankets.size(kind)
	if Stickers.has(kind):
		return Stickers.size(kind)
	return null


static func size(kind: String) -> Vector3:
	var told = load("res://scripts/finished_pieces.gd").size_of(kind)   # (one of them came off the disk: its script needn't be read for this)
	if told != null:
		return told
	if use_owners and Owners.OF.get(kind, "") != "":
		return DanceFloor.size() if kind == "dance_floor" else _part(Owners.OF[kind]).size(kind)
	if not (use_owners and Owners.OF.get(kind) == ""):
		var other = _other_size(kind)
		if other != null:
			return other
	var b: Dictionary = _built(kind, 0)
	return b["size"]


# What another script makes, asked one after the other (null: built here).
static func _other(kind: String, look: int) -> Node3D:
	if kind in PowerTriggers.KINDS:   # (powerables)
		return PowerTriggers.make(kind, look)
	if kind in PLANTS:
		return Plants.make(kind, look)
	if kind in SmallThings.KINDS:
		return SmallThings.make(kind)
	if kind in HOLY_LIGHTS:
		return HolyLights.make(kind, look)
	if kind in WaysideShrine.KINDS:
		return WaysideShrine.make(kind, look)
	if kind in CLOUD_HOUSES:
		return RoofSolids.onto(CloudHouses.make(kind, look), kind, look)
	if kind in HolyHouses.KINDS:
		return RoofSolids.onto(HolyHouses.make(kind, look), kind, look)
	if kind in PearlyCheckpoint.KINDS:
		return RoofSolids.onto(PearlyCheckpoint.make(kind, look), kind, look)
	if kind in HellGate.KINDS:
		return RoofSolids.onto(HellGate.make(kind, look), kind, look)
	if kind in GallowsStocks.KINDS:
		return GallowsStocks.make(kind, look)
	if Hoops.has(kind):
		return Hoops.make(kind, look)
	if VolleyNet.has(kind):
		return VolleyNet.make(kind, look)
	if NetCourts.has(kind):
		return NetCourts.make(kind, look)
	if NetGear.has(kind):
		return NetGear.make(kind, look)
	if HotTub.has(kind):
		return HotTub.make(kind, look)
	if Firepit.has(kind):
		return Firepit.make(kind, look)
	if Outhouse.has(kind):
		return Outhouse.make(kind, look)
	if kind in BoneBridge.KINDS:
		return BoneBridge.make(kind, look)
	if SwampPieces.has(kind):
		return SwampPieces.make(kind, look)
	if kind in TreeOfLife.KINDS:
		return TreeOfLife.make(kind, look)
	if kind in SwingOak.KINDS:
		return SwingOak.make(kind, look)
	if kind in TREES:
		return Trees.make(kind, look)
	if kind in SIGNS:
		return RoadSigns.make(kind, look)
	if kind in CURBS:
		# (Sara, Nov 28: curbs take a colour and a condition, like the street pieces: the same wear looks, and
		# Creative tints them the way it tints a structure)
		var curb: Node3D = Curbs.make(kind)
		load("res://scripts/models.gd")._add_grime(curb, look)
		return curb
	if kind in HOOKS:
		return Hooks.make(kind)
	if kind in WATERFALLS:
		return Waterfall.make(kind, look)
	if kind in PLAYGROUND:
		return Playground.make(kind, look)
	if kind in RIDES:
		return Rides.make(kind, look)
	if kind in PARTY:
		return DanceFloor.make(kind, look) if kind == "dance_floor" else Disco.make(kind, look)
	if kind in LOGS:
		return LogCabin.make(kind, look)
	if kind in SANDPILES:
		return SandPile.make(kind, look)
	if kind in AshStone.KINDS:
		return AshStone.make(kind, look)
	if AcrePieces.has(kind):
		return AcrePieces.make(kind, look)
	if WinterPieces.has(kind):
		return WinterPieces.make(kind, look)
	if DayPieces.has(kind):
		return DayPieces.make(kind, look)
	if NeonSigns.has(kind):
		return NeonSigns.make(kind, look)
	if WetStreet.has(kind):
		return WetStreet.make(kind, look)
	if UndercroftPieces.has(kind):
		return UndercroftPieces.make(kind, look)
	if AcreHeights.has(kind):
		return AcreHeights.make(kind, look)
	if WellDonePieces.has(kind):
		return WellDonePieces.make(kind, look)
	if MuseumPieces.has(kind):
		return MuseumPieces.make(kind, look)
	if FunfairPieces.has(kind):
		return FunfairPieces.make(kind, look)
	if OfficePieces.has(kind):
		return OfficePieces.make(kind, look)
	if HaloWorksPieces.has(kind):
		return HaloWorksPieces.make(kind, look)
	if ChoirPieces.has(kind):
		return ChoirPieces.make(kind, look)
	if LostPieces.has(kind):
		return LostPieces.make(kind, look)
	if SkyPieces.has(kind):
		return SkyPieces.make(kind, look)
	if Blankets.has(kind):
		return Blankets.make(kind, look)
	if Stickers.has(kind):
		return Stickers.make(kind, look)
	return null


# `sign`: the words on a building that carries a name board (the corner shop's; null = its own default name,
# "" = a blank board). A map piece's "sign" key.
static func make(kind: String, look: int = 0, sign = null) -> Node3D:
	# (Dec 26: no solid that stands the physics still, then no round deck that a crate falls into)
	return load("res://scripts/flat_solids.gd").mend(load("res://scripts/light_solids.gd").on(_made(kind, look, sign)))


static func _made(kind: String, look: int, sign) -> Node3D:
	if use_owners and Owners.OF.has(kind) and Owners.OF[kind] != "":
		var by := _part(Owners.OF[kind])
		if Owners.OF[kind] in ["SmallThings", "Hooks", "Curbs"]:   # (no looks of their own)
			var plain: Node3D = by.make(kind)
			if Owners.OF[kind] == "Curbs":
				load("res://scripts/models.gd")._add_grime(plain, look)   # (as in _other)
			return plain
		var made: Node3D = by.make(kind, look)
		return RoofSolids.onto(made, kind, look) if Owners.OF[kind] in ["CloudHouses", "HolyHouses", "PearlyCheckpoint", "HellGate"] else made
	if not (use_owners and Owners.OF.get(kind) == ""):
		var other := _other(kind, look)
		if other != null:
			return other
	if not KINDS.has(kind):
		kind = "cottage"
	var b: Dictionary = _built(kind, clampi(look, 0, 3))
	var root := Node3D.new()
	root.name = "Building"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = b["mesh"]
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	var leaves: StaticBody3D = null
	for s in b["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		if s.size() > 2:   # (a window's open leaf, house_kit.gd window_collide: as solid as the rest, but the camera looks through it)
			if leaves == null:
				leaves = StaticBody3D.new()
				leaves.name = "Leaves"
				leaves.collision_layer = 1
				leaves.set_meta("see_through", true)
				root.add_child(leaves)
			leaves.add_child(cs)
			continue
		body.add_child(cs)
	if b["marks"].has("glow"):   # the demon den's fire pit lights the room red
		var glow := OmniLight3D.new()
		glow.name = "Glow"
		glow.light_color = Color(1.0, 0.3, 0.12)
		glow.light_energy = 1.3
		glow.omni_range = 5.5
		glow.position = b["marks"]["glow"]
		root.add_child(glow)
	if kind == "den":   # (horns, fangs, spikes, furniture, fire and smoke: everything too fine for boxes)
		DemonDen.dress(root, clampi(look, 0, 3))
	if kind == "chapel":   # (door leaves and their ironwork, the chandelier, the relics, the finial, the rose's ring)
		ChapelDress.dress(root, clampi(look, 0, 3), _mat(BOARDS, Graphics.quality <= 0))
		load("res://scripts/finish2_b14.gd").chapel(root)   # (its pews and its font, Dec 24)
	if kind == "ruin":
		RuinHouse.dress(root, clampi(look, 0, 3))
	if kind == "cottage" and Graphics.quality > 0:   # (what grows in its window box)
		load("res://scripts/flora.gd").window_box(root, Vector3(1.6, 0.86, 3.0 + 0.19), 1.36, look)
	if kind == "cottage":   # (and the soil it grows in: it grew out of the box's painted lid, Dec 20)
		load("res://scripts/potting.gd").box(root, Vector3(1.6, 0.88, 3.0 + 0.19), 1.43, 0.19)
	if kind == "music":
		MusicStore.dress(root, look)
	if kind == "bakery":
		Bakery.dress(root, look)
	if kind == "classroom":
		Classroom.dress(root, look)
	if kind == "demon_school":
		DemonSchool.dress(root, look)
	if kind == "demon_store":
		DemonStore.dress(root, look)
	if kind == "shop":
		HouseShop.dress(root, look, sign)
	if kind == "cottage":
		HouseCottage.dress(root, look)
	if kind == "townhouse":
		HouseTownhouse.dress(root, look)
		for u: float in [-2.4, 2.4]:   # (its window boxes were solid blocks, Dec 20)
			load("res://scripts/potting.gd").box(root, Vector3(u, HouseTownhouse.F2 + 0.71, HouseTownhouse.D * 0.5 + 0.22), 1.33, 0.17)
			if Graphics.quality > 0:   # (Ted, Dec 20: "Yes, flowers in the walk-in Townhouse's upstairs window boxes")
				var had := root.get_child_count()
				load("res://scripts/flora.gd").window_box(root, Vector3(u, HouseTownhouse.F2 + 0.7, HouseTownhouse.D * 0.5 + 0.245), 1.27, look + int(u > 0.0))
				for fi in range(had, root.get_child_count()):   # (named so holy_houses.gd drops them: the holy and hellish ones grow their own)
					root.get_child(fi).name = "BoxSoilFlowers%d" % fi
	if kind == "barn":
		HouseBarn.dress(root, look)
	if kind == "tavern":
		Tavern.dress(root, look)
	if kind == "log_lodge":
		LogLodge.dress(root, look)
	if kind == "computer_shop":
		ComputerShop.dress(root, look)
	if kind == "pawn_shop":
		PawnShop.dress(root, look)
	if kind == "forge":
		BrimstoneForge.dress(root, look)
	if kind == "laundromat":
		Laundromat.dress(root, look)
	if kind == "crooked_crypt":
		CrookedCrypt.dress(root, look)
	if kind == "cloister":
		Cloister.dress(root, look)
	if kind == "darkhouse":
		Darkhouse.dress(root, look)
	if kind == "lighthouse":
		Lighthouse.dress(root, look)
	if kind == "halo_cafe":
		HaloCafe.dress(root, look)
	if kind == "butcher_shop":
		ButcherShop.dress(root, look)
	if kind == "dumpster_open":
		Finish2B12.dumpster(root, clampi(look, 0, 3), _c(DUMPSTER_PAINT[clampi(look, 0, 3)]))
	Finish2B9.hang(root, kind, look)   # (moldings, coffers, painted beams, hanging lamps: Dec 24)
	Finish2B12s.hang(root, kind, look)   # (windows, vents, meters and pipes on the shops' backs: Dec 24)
	if b["marks"].has("bell"):
		var bell: Node3D = ChapelBell.new()
		bell.name = "Bell"
		bell.position = b["marks"]["bell"]
		# (Sara, Nov 27: at full size in the first cote it hung into the roofline, so it was shrunk to 0.72.
		# Ted, Nov 29: "the bell looks teeny-tiny compared to the structure, more like a hand-bell": 2.6 times
		# that now, in a cote built tall and wide enough for it to hang clear of the ridge.)
		bell.scale = Vector3.ONE * 1.9
		root.add_child(bell)
	if kind == "bakery":   # (its steel shows the kitchen: Dec 30)
		load("res://scripts/kitchen_light.gd").on(root)
	# (Dec 9 night, frame cost: the furniture and fittings inside the outer walls are their own mesh, which fades
	# out past 40 m and casts no sun shadow on Low: perf.gd)
	Perf.split_inside(root, kind)
	if load("res://scripts/models.gd").festive and SnowCaps.has(kind):   # (a snowy map, Dec 23: snow on its roofs, lights along its eaves)
		root.add_child(SnowCaps.make(kind, look))
	return root


# Flicker check (tests/test_models.gd; Ted, Nov 26, again: "your eyes are better than mine"): places where two
# faces facing the same way lie in (almost) one plane and overlap, which flicker as the camera moves.
# Returns [[where, material a, material b, overlap m2], ...].
# A sports court's floor: how high its flat part lies (0: this kind has none), and whether a spot (x, z from its middle) is on it.
static func court_floor(kind: String) -> float:
	return preload("res://scripts/court_floors.gd").floor_y(kind)


static func on_court(kind: String, at: Vector2, s := Vector3.ONE) -> bool:
	return preload("res://scripts/court_floors.gd").on_floor(kind, at, s)


# Every window a walk-in kind draws open (Ted, Dec 7: "any slightly open window must let a demon run out"):
# [the middle of the clear opening on its sill, out] in building space, from the kind's own `open_windows(look)`.
static func open_windows(kind: String, look := 0) -> Array:
	var scr: GDScript = {"bakery": Bakery, "classroom": Classroom, "demon_school": DemonSchool, "demon_store": DemonStore,
			"shop": HouseShop, "cottage": HouseCottage, "townhouse": HouseTownhouse, "barn": HouseBarn, "tavern": Tavern, "log_lodge": LogLodge, "computer_shop": ComputerShop, "pawn_shop": PawnShop, "forge": BrimstoneForge, "laundromat": Laundromat, "crooked_crypt": CrookedCrypt, "cloister": Cloister, "lighthouse": Lighthouse, "darkhouse": Darkhouse, "halo_cafe": HaloCafe, "butcher_shop": ButcherShop, "music": MusicStore,
			"ruin": RuinHouse, "den": DemonDen}.get(kind)
	if scr == null:
		return []
	for m: Dictionary in scr.get_script_method_list():
		if m["name"] == "open_windows":
			return scr.call("open_windows", look)
	return []


static func coplanar_faces(kind: String, look := 0) -> Array:
	if kind in TREES or kind in SIGNS or kind in CURBS or kind in WATERFALLS or kind in PLAYGROUND or kind in RIDES \
			or kind in PARTY or kind in LOGS or kind in SANDPILES or kind in WaysideShrine.KINDS or kind in CLOUD_HOUSES or kind in PearlyCheckpoint.KINDS or kind in HellGate.KINDS \
			or AcrePieces.has(kind) or kind in GallowsStocks.KINDS or kind in BoneBridge.KINDS or kind in TreeOfLife.KINDS or kind in HolyHouses.KINDS or Outhouse.has(kind) or Hoops.has(kind) or VolleyNet.has(kind) or NetCourts.has(kind) or NetGear.has(kind) or HotTub.has(kind) or Firepit.has(kind) \
			or kind in AshStone.KINDS or SwampPieces.has(kind) or WinterPieces.has(kind) or NeonSigns.has(kind) or WetStreet.has(kind) or UndercroftPieces.has(kind) or AcreHeights.has(kind) or DayPieces.has(kind) or WellDonePieces.has(kind) or MuseumPieces.has(kind) or FunfairPieces.has(kind) or OfficePieces.has(kind) or HaloWorksPieces.has(kind) or ChoirPieces.has(kind) or Blankets.has(kind) or Stickers.has(kind) or LostPieces.has(kind) or SkyPieces.has(kind):
		return []   # (no boxes in a tree; a sign's layers are millimetres apart on purpose, not coplanar)
	var b := Bld.new()
	b.record = true
	match kind:
		"cottage": _cottage(b, look)
		"townhouse": _townhouse(b, look)
		"shop": _shop(b, look)
		"music": MusicStore.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"bakery": Bakery.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"classroom": Classroom.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"demon_school": DemonSchool.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"demon_store": DemonStore.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"barn": _barn(b, look)
		"tavern": Tavern.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"log_lodge": LogLodge.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"computer_shop": ComputerShop.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"pawn_shop": PawnShop.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"forge": BrimstoneForge.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"laundromat": Laundromat.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"crooked_crypt": CrookedCrypt.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"cloister": Cloister.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"lighthouse": Lighthouse.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"darkhouse": Darkhouse.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"halo_cafe": HaloCafe.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"butcher_shop": ButcherShop.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"chapel": _chapel(b, look)
		"den": _den(b, look)
		"ruin": _ruin(b, look)
	var buckets := {}
	for t in b.tris:
		var n: Vector3 = t[3]
		var key := "%d,%d,%d" % [roundi(n.x * 50.0), roundi(n.y * 50.0), roundi(n.z * 50.0)]
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(t)
	var out := []
	var seen := {}
	for key in buckets:
		var list: Array = buckets[key]
		for i in list.size():
			var t1: Array = list[i]
			var n: Vector3 = t1[3]
			if n.y < -0.9 and t1[0].y < 0.01:
				continue   # (undersides on the ground: never seen)
			var d1: float = n.dot(t1[0])
			var ax := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			var ay := n.cross(ax)
			var p1 := PackedVector2Array([Vector2(t1[0].dot(ax), t1[0].dot(ay)), Vector2(t1[1].dot(ax), t1[1].dot(ay)), Vector2(t1[2].dot(ax), t1[2].dot(ay))])
			for j in range(i + 1, list.size()):
				var t2: Array = list[j]
				if t2[4] == t1[4] or n.dot(t2[3]) < 0.9995 or absf(n.dot(t2[0]) - d1) > 0.003:
					continue
				var pair := "%d_%d" % [mini(t1[4], t2[4]), maxi(t1[4], t2[4])]
				if seen.has(pair):
					continue
				var p2 := PackedVector2Array([Vector2(t2[0].dot(ax), t2[0].dot(ay)), Vector2(t2[1].dot(ax), t2[1].dot(ay)), Vector2(t2[2].dot(ax), t2[2].dot(ay))])
				var area := 0.0
				for poly in Geometry2D.intersect_polygons(p1, p2):
					var pa := 0.0
					for k in poly.size():
						pa += poly[k].cross(poly[(k + 1) % poly.size()])
					area += absf(pa) * 0.5
				if area > 0.0004:
					seen[pair] = true
					out.append([(t1[0] + t1[1] + t1[2]) / 3.0, t1[5], t2[5], area, n, (t2[0] + t2[1] + t2[2]) / 3.0])
	return out


# ---------------------------------------------------------------- internals

static func _built(kind: String, look: int) -> Dictionary:
	if not KINDS.has(kind):
		kind = "cottage"
	var low := Graphics.quality <= 0
	var key := "%s_%d_%d%s" % [kind, look, int(low), "_shut" if load("res://scripts/house_kit.gd").shut_all else ""]
	if _cache.has(key):
		return _cache[key]
	var b := Bld.new()
	match kind:
		"cottage": _cottage(b, look)
		"townhouse": _townhouse(b, look)
		"shop": _shop(b, look)
		"music": MusicStore.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"bakery": Bakery.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"classroom": Classroom.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"demon_school": DemonSchool.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"demon_store": DemonStore.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"barn": _barn(b, look)
		"tavern": Tavern.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"log_lodge": LogLodge.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"computer_shop": ComputerShop.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"pawn_shop": PawnShop.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"forge": BrimstoneForge.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"laundromat": Laundromat.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"crooked_crypt": CrookedCrypt.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"cloister": Cloister.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"lighthouse": Lighthouse.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"darkhouse": Darkhouse.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"halo_cafe": HaloCafe.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"butcher_shop": ButcherShop.build(b, look, load("res://scripts/hollow_buildings.gd"))
		"chapel": _chapel(b, look)
		"den": _den(b, look)
		"ruin": _ruin(b, look)
		"gate", "gate_open", "arch_gate", "arch_gate_open":
			_gate(b, look, kind.begins_with("arch"), kind.ends_with("open"))
		"dumpster_open": _dumpster(b, look)
	var mesh := ArrayMesh.new()
	var keys: Array = b.sts.keys()
	keys.sort()
	for m in keys:
		var st: SurfaceTool = b.sts[m]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m, low))
		mesh.surface_set_name(mesh.get_surface_count() - 1, "m%d" % int(m))
	mesh = Finish2B9.unbury(mesh, kind)
	var sz := Vector3(2.0 * maxf(absf(b.lo.x), absf(b.hi.x)), b.hi.y, 2.0 * maxf(absf(b.lo.z), absf(b.hi.z)))
	RoofSolids.add(kind, look, b.shapes)   # (eaves, cornices, awnings and ridges that were only drawn: Dec 20)
	var out := {"mesh": mesh, "shapes": b.shapes, "size": sz, "marks": b.marks}
	_cache[key] = out
	return out


static func _mat(m: int, low: bool) -> ShaderMaterial:
	if m >= Finish2B9.WALL:   # (upper walls and ceilings: Dec 24)
		return Finish2B9.shell_material(m, low)
	if m == HouseKit.THATCH:   # (the straw roofs: finish2_b12.gd)
		return Finish2B12.thatch()
	if m >= HouseKit.THATCH and m < HouseKit.THATCH + 100:
		return HouseKit.material(m, low)
	if m >= DemonSchool.BRICK:
		return DemonSchool.material(m, low)
	if m >= MusicStore.BRICKW:
		return MusicStore.material(m, low)
	if m >= RuinHouse.RUBBLE:
		return RuinHouse.material(m, low)
	if m >= DemonDen.BRICK:   # (the Demon Den's own surfaces)
		return DemonDen.shell_material(m, low)
	var key := m * 2 + int(low)
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(load("res://scripts/kitchen_light.gd").into(SHADER.replace("void fragment() {", WoodGrain.GLSL + "\nvoid fragment() {")))
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	sm.set_shader_parameter("mode", m)
	sm.set_shader_parameter("detail", not low)
	if (m == PAVED or m == FLAG) and not low:
		sm.set_shader_parameter("paving_tex", load("res://assets/textures/ground_ai/flagstones.png"))
		sm.set_shader_parameter("paving_h", load("res://assets/textures/ground_ai/flagstones_h.png"))
	_mats[key] = sm
	return sm


static func _c(hex: String) -> Color:
	return Color(hex)


static func _op(u: float, w: float, b: float, t: float, k: String = "win") -> Dictionary:
	return {"u": u, "w": w, "b": b, "t": t, "k": k}


# A step between two corners, its riser facing `out`: sawn blocks side by side, the joints going over the edge from riser to tread.
# nth: which step of the flight (0 to 7), so the joints of two steps don't line up.
static func step(b: Bld, p0: Vector3, p1: Vector3, out: Vector3, nth: int, col: Color, collide := true) -> void:
	var bas := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	b.box(STEP, (p0 + p1) * 0.5, (bas.transposed() * (p1 - p0)).abs(), Color(col, 1.0 - nth / 8.0), collide, bas)


# A squared timber 0.2 m thick from a to b (centre line), solid, with the grain along it. (Solid whatever its
# size since Dec 3, Ted: "the rafters and support beams, of all buildings, internal and external, should have
# collision boxes, so props can hide up higher there". Rafters and braces are thinner than 0.2 and weren't.)
static func _beam(b: Bld, a: Vector3, c: Vector3, col: Color, size := Vector2(0.2, 0.2)) -> void:
	var dir := (c - a).normalized()
	var x := Vector3.UP.cross(dir)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var bas := Basis(x, dir.cross(x), dir)
	b.grain = dir
	b.grain_off = WoodGrain.offset_for(a + c)
	b.box(TIMBER, (a + c) * 0.5, Vector3(size.x, size.y, a.distance_to(c)), col, true, bas)
	b.grain = Vector3.ZERO


# Where a 0.2 m beam's foot goes (at xz) so its lowest corner just touches the floor, the other end at `other`.
static func _on_floor(other: Vector3, xz: Vector3) -> Vector3:
	var f := Vector3(xz.x, FLOOR + 0.1, xz.z)
	for i in 3:
		var dir := (other - f).normalized()
		f.y = FLOOR + 0.1 * Vector2(dir.x, dir.z).length() + 0.002
	return f


# The dark hole in a wall's face where a joist's end goes in (centre on the face, out = the way the face looks).
static func _pocket(b: Bld, c: Vector3, out: Vector3, size: Vector2, wall: Color) -> void:
	var dark := wall.darkened(0.75)
	if absf(out.z) > 0.5:
		b.ab(TRIM, c + Vector3(-size.x * 0.5, -size.y * 0.5, -out.z * 0.02), c + Vector3(size.x * 0.5, size.y * 0.5, out.z * 0.012), dark, false)
	else:
		b.ab(TRIM, c + Vector3(-out.x * 0.02, -size.y * 0.5, -size.x * 0.5), c + Vector3(out.x * 0.012, size.y * 0.5, size.x * 0.5), dark, false)


# What holds a tie beam's end at the wall (Ted, Nov 29: "where the wooden beams attach to the walls, they just
# sort of end there. Let's add bracing"). `at` = the middle of the beam's underside at the wall's face, `inn` =
# the way into the room along the beam (an axis). A stone corbel on the wall and a timber knee brace from it
# up to the beam. busted: 1 = the brace snapped off short, 2 = twisted off the beam and hanging askew (the ruin).
static func _knee(b: Bld, at: Vector3, inn: Vector3, col: Color, stone: Color, reach := 0.6, busted := 0, mat := TRIM) -> void:
	var side := inn.cross(Vector3.UP)
	var foot := at + Vector3(0, -reach, 0) + inn * 0.08
	var head := at + inn * reach + Vector3(0, 0.03, 0)
	if busted == 0:
		# (Ted, Nov 29: the braces "are floating above some supports. The wood needs to extend into the support."
		# The brace's foot ended square in the air over the corbel. It runs on down into the stone now, and up
		# into the beam.)
		var along := (head - foot).normalized()
		foot -= along * 0.2
		head += along * 0.07
	if busted == 1:
		head = foot.lerp(head, 0.42)
	elif busted == 2:
		head += side * 0.22 + Vector3(0, -0.2, 0) - inn * 0.05
	_beam(b, foot, head, col, Vector2(0.12, 0.14))
	var c0 := at + Vector3(0, -reach - 0.3, 0)
	b.ab(mat, c0 - side * 0.11 - inn * 0.02, c0 + side * 0.11 + inn * 0.13 + Vector3(0, 0.12, 0), stone.darkened(0.08), false)
	b.ab(mat, c0 - side * 0.13 - inn * 0.035 + Vector3(0, 0.12, 0), c0 + side * 0.13 + inn * 0.24 + Vector3(0, 0.2, 0), stone, false)
	if busted == 0:   # (the stone the brace's foot is let into)
		b.ab(mat, c0 - side * 0.105 - inn * 0.03 + Vector3(0, 0.2, 0), c0 + side * 0.105 + inn * 0.2 + Vector3(0, 0.34, 0), stone.darkened(0.04), false)


# The same job where there is no room for a brace (a cottage's beams end over its door and windows): a timber
# bolster under the beam's end, in two steps.
static func _bolster(b: Bld, at: Vector3, inn: Vector3, col: Color) -> void:
	var side := inn.cross(Vector3.UP)
	_timber(b, at - side * 0.085 - inn * 0.01 + Vector3(0, -0.05, 0), at + side * 0.085 + inn * 0.46 + Vector3(0, 0.004, 0), col.darkened(0.12))
	_timber(b, at - side * 0.07 - inn * 0.01 + Vector3(0, -0.1, 0), at + side * 0.07 + inn * 0.26 + Vector3(0, -0.058, 0), col.darkened(0.2))


# A squared timber between two corners, the grain along its longest side. `collide`: a box to bump into as well
# (the drawn timber stays a looks-only piece, a few mm proud, so it never shares a plane with what it meets).
static func _timber(b: Bld, p0: Vector3, p1: Vector3, col: Color, collide := false) -> void:
	var s := (p1 - p0).abs()
	b.grain = Vector3.RIGHT if s.x >= s.y and s.x >= s.z else (Vector3.UP if s.y >= s.z else Vector3.BACK)
	b.grain_off = WoodGrain.offset_for(p0 + p1)
	b.ab(TIMBER, p0, p1, col, false)
	if collide:
		b.solid(p0, p1)
	b.grain = Vector3.ZERO


# A slatted wooden display crate on the floor (empty: maps put real props on it). Solid, so things sit on it.
static func _crate(b: Bld, at: Vector3) -> void:
	var wood := Color("#9a7448")
	var s := Vector3(0.7, 0.45, 0.5)
	b.ab(BOARDS, at + Vector3(-s.x * 0.5, 0, -s.z * 0.5), at + Vector3(s.x * 0.5, s.y, s.z * 0.5), wood)


# ---------------------------------------------------------------- the builder

class Bld:
	var sts := {}
	var marks := {}   # named spots for things that aren't part of the mesh (the chapel's bell)
	var shapes: Array = []
	var grain := Vector3.ZERO   # TIMBER: the way the wood grain runs (set while a beam is drawn)
	var grain_off := Vector2.ZERO   # ...and where in the grain this beam starts (so no two look alike)
	var _walling := false   # (a wall is being drawn: its pieces' grain has to run on from one to the next)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	# For the flicker check (coplanar_faces): every triangle drawn, with which face it belongs to.
	var record := false
	var tris: Array = []   # [a, b, c, normal, face id, material]
	var _face := 0
	var _in_quad := false
	# An arched opening is cut in level steps. With this set there are more of them and none comes inside the
	# true curve (the arch stones cover what is left outside it): the chapel, whose steps showed in every
	# window and its doorway (Ted, Nov 29: "the window arches are all clipping into the space that should
	# just have window in it").
	var true_arch := false

	func _st(m: int) -> SurfaceTool:
		if not sts.has(m):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			sts[m] = s
		return sts[m]

	func _uv(p: Vector3, n: Vector3, bas: Basis) -> Vector2:
		if grain != Vector3.ZERO:
			var across := n.cross(grain)
			if across.length() < 0.1:   # the sawn end: end grain
				var t1 := grain.cross(Vector3.UP if absf(grain.y) < 0.9 else Vector3.RIGHT).normalized()
				return Vector2(p.dot(t1) * 3.0, p.dot(grain.cross(t1)) * 3.0)
			return Vector2(p.dot(grain), p.dot(across.normalized())) + grain_off
		if absf(n.y) > 0.7:
			return Vector2(p.dot(bas.x), p.dot(bas.z))
		var t := Vector3.UP.cross(n)
		if t.length() < 0.01:
			t = bas.x
		t = t.normalized()
		return Vector2(p.dot(t), p.y)

	func tri(m: int, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, bas := Basis()) -> void:
		if (b - a).cross(c - a).dot(n) > 0.0:
			var tmp := b
			b = c
			c = tmp
		if record:
			if not _in_quad:
				_face += 1
			tris.append([a, b, c, n.normalized(), _face, m])
		var s := _st(m)
		var lc := col.srgb_to_linear()
		for p in [a, b, c]:
			s.set_color(lc)
			s.set_normal(n)
			s.set_uv(_uv(p, n, bas))
			s.add_vertex(p)
			lo = lo.min(p)
			hi = hi.max(p)

	func quad(m: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, bas := Basis()) -> void:
		_face += 1
		_in_quad = true
		tri(m, a, b, c, n, col, bas)
		tri(m, a, c, d, n, col, bas)
		_in_quad = false

	# A box (centre, full size), optionally rotated; collide adds a BoxShape3D.
	func box(m: int, c: Vector3, s: Vector3, col: Color, collide := true, bas := Basis()) -> void:
		var auto_grain := (m == TIMBER or m == MUSIC_PAINT) and grain == Vector3.ZERO
		# (the clean paint's grain went level across everything: over the shops' upright window boards and posts, and
		# across shelves and sills that run front to back. Its boards and posts get theirs along them; its walls, in
		# pieces round their openings, and everything that lies left to right were right already)
		if m == MUSIC_PAINT_CLEAN and not _walling and grain == Vector3.ZERO:
			auto_grain = s.y > maxf(s.x, s.z) or (s.z > maxf(s.x, s.y) and maxf(s.x, s.y) < 0.6)
		if auto_grain:   # (the grain runs along the longest side, from a spot in it of this piece's own)
			var k := 0 if s.x >= s.y and s.x >= s.z else (1 if s.y >= s.z else 2)
			grain = (bas.x if k == 0 else (bas.y if k == 1 else bas.z)).normalized()
			grain_off = WoodGrain.offset_for(c)
		_box(m, c, s, col, collide, bas)
		if auto_grain:
			grain = Vector3.ZERO

	func _box(m: int, c: Vector3, s: Vector3, col: Color, collide: bool, bas: Basis) -> void:
		var h := s * 0.5
		var axes := [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
		for i in 3:
			for sg in [-1.0, 1.0]:
				var n: Vector3 = axes[i] * sg
				var a1: Vector3 = axes[(i + 1) % 3] * h[(i + 1) % 3]
				var a2: Vector3 = axes[(i + 2) % 3] * h[(i + 2) % 3]
				var fc: Vector3 = c + n * h[i]
				quad(m, fc - a1 - a2, fc + a1 - a2, fc + a1 + a2, fc - a1 + a2, n, col, bas)
		if collide:
			cbox(c, s, bas)

	func cbox(c: Vector3, s: Vector3, bas := Basis()) -> void:
		var sh := BoxShape3D.new()
		sh.size = s
		shapes.append([sh, Transform3D(bas, c)])

	# A box to bump into between two corners, drawn by something else (a looks-only piece stands a few mm proud,
	# so drawing it solid would put its faces in the planes of what it touches).
	func solid(p0: Vector3, p1: Vector3) -> void:
		cbox((p0 + p1) * 0.5, (p1 - p0).abs())

	# A looks-only piece (drawn as ab(..., false) always drew it) with a box to bump into as well.
	func ab_solid(m: int, p0: Vector3, p1: Vector3, col: Color) -> void:
		ab(m, p0, p1, col, false)
		solid(p0, p1)

	func ab(m: int, p0: Vector3, p1: Vector3, col: Color, collide := true, grow := Vector3.ONE * 0.004) -> void:
		var a := p0.min(p1)
		var b := p0.max(p1)
		if not collide:
			# Looks-only pieces (trim, beams, bands) stand a few mm proud on every side, so none of
			# their faces lies in the very plane of a wall's, floor's or another piece's face: two surfaces in
			# one plane flicker as the camera moves (Ted, Nov 26: tops and bottoms of walls, door frames).
			a -= grow
			b += grow
		if (b - a).x < 0.001 or (b - a).y < 0.001 or (b - a).z < 0.001:
			return
		box(m, (a + b) * 0.5, b - a, col, collide)

	# Wall-local box: axis 0 runs along X (fixed z = c), axis 1 along Z (fixed x = c).
	func wl(m: int, axis: int, c: float, u0: float, u1: float, y0: float, y1: float, th: float, col: Color, collide := true) -> void:
		if u1 - u0 < 0.001 or y1 - y0 < 0.001:
			return
		# (a looks-only wall piece doesn't grow along the wall: grown that way, the pieces a wall is cut into
		# overlapped by 8 mm at every seam, in one plane, and flickered there. Nov 26, found by coplanar_faces)
		if axis == 0:
			ab(m, Vector3(u0, y0, c - th * 0.5), Vector3(u1, y1, c + th * 0.5), col, collide, Vector3(0, 0.004, 0.004))
		else:
			ab(m, Vector3(c - th * 0.5, y0, u0), Vector3(c + th * 0.5, y1, u1), col, collide, Vector3(0.004, 0.004, 0))

	# A wall from a0 to a1 with rectangular (or arched) openings cut out.
	func wall(m: int, axis: int, c: float, a0: float, a1: float, y0: float, y1: float, th: float, ops: Array, col: Color, collide := true) -> void:
		var sorted := ops.duplicate()
		sorted.sort_custom(func(p, q): return p["u"] < q["u"])
		var cur := a0
		_walling = true
		for op in sorted:
			var u0: float = op["u"] - op["w"] * 0.5
			var u1: float = op["u"] + op["w"] * 0.5
			wl(m, axis, c, cur, u0, y0, y1, th, col, collide)
			wl(m, axis, c, u0, u1, y0, minf(op["b"], y1), th, col, collide)
			wl(m, axis, c, u0, u1, maxf(op["t"], y0), y1, th, col, collide)
			if op["k"] == "arch":
				var r: float = op["w"] * 0.5
				var spring: float = op["t"] - r
				var steps := 10 if true_arch else 6
				for k in steps:
					var ya := spring + r * k / steps
					var yb := spring + r * (k + 1) / steps
					var ext := sqrt(maxf(0.0, r * r - pow((ya if true_arch else yb) - spring, 2.0)))
					if ya < y0 or yb > y1 or (true_arch and r - ext < 0.012):   # (a sliver a few mm wide would lie in the jamb's own plane)
						continue
					wl(m, axis, c, u0, op["u"] - ext, ya, yb, th, col, collide)
					wl(m, axis, c, op["u"] + ext, u1, ya, yb, th, col, collide)
			cur = u1
		wl(m, axis, c, cur, a1, y0, y1, th, col, collide)
		_walling = false

	# Trim around openings: jambs, lintel, sills, shutters, arch stones.
	func frames(axis: int, c: float, out: float, th: float, ops: Array, trim: Color, shut = null, mat := TRIM) -> void:
		for op in ops:
			var u: float = op["u"]
			var u0: float = u - op["w"] * 0.5
			var u1: float = u + op["w"] * 0.5
			var b: float = op["b"]
			var t: float = op["t"]
			var k: String = op["k"]
			var fw := 0.14
			var dep := th + 0.1
			if k == "hole":
				continue
			if k == "arch":
				var r: float = op["w"] * 0.5
				var spring := t - r
				wl(mat, axis, c, u0 - fw, u0 + 0.02, b, spring, dep, trim, false)
				wl(mat, axis, c, u1 - 0.02, u1 + fw, b, spring, dep, trim, false)
				var n := maxi(9, roundi(PI * r / 0.11)) if true_arch else 9   # (more, smaller stones: a rounder ring)
				for i in n:
					var ang := PI * (i + 0.5) / n
					var p := Vector2(cos(ang), sin(ang)) * (r + fw * 0.5)
					var rot := ang - PI * 0.5
					var bas: Basis
					var cc: Vector3
					if axis == 0:
						bas = Basis(Vector3(0, 0, 1), rot)
						cc = Vector3(u + p.x, spring + p.y, c)
					else:
						bas = Basis(Vector3(1, 0, 0), -rot)
						cc = Vector3(c, spring + p.y, u + p.x)
					# (alternate stones stand a little further out than their neighbours and the jambs, so no two
					# that touch have their faces in one plane)
					var sd := dep + 0.02 * (1 + i % 2)
					var sz := Vector3(PI * r / n * 1.02 + 0.03, fw + 0.04, sd) if axis == 0 else Vector3(sd, fw + 0.04, PI * r / n * 1.02 + 0.03)
					box(mat, cc, sz, trim, false, bas)
				if b > FLOOR + 0.05:
					wl(mat, axis, c + out * 0.06, u0 - 0.08, u1 + 0.08, b - 0.1, b + 0.012, dep + 0.08, trim, false)
				continue
			# (Ted, Nov 26: "glitchy, flashy" surfaces round the openings. The trim's inner faces lay exactly on
			# the wall's cut faces, and the lintel's front on the jambs': two surfaces in one plane flicker. The
			# trim now stands a hair proud into the opening, and the lintel a hair in front of the jambs.)
			var lip := 0.012
			wl(mat, axis, c, u0 - fw, u0 + lip, b, t, dep, trim, false)
			wl(mat, axis, c, u1 - lip, u1 + fw, b, t, dep, trim, false)
			wl(mat, axis, c, u0 - fw - lip, u1 + fw + lip, t - lip, t + fw, dep + 0.024, trim, false)
			if k == "win":
				# (the sill sticks out further than the jambs but not as far in: its inside face lay in the jambs')
				wl(mat, axis, c + out * 0.08, u0 - 0.2, u1 + 0.2, b - 0.12, b + lip, dep + 0.12, trim, false)
				if shut != null:
					var sc: float = c + out * (th * 0.5 + 0.07)
					var sw: float = op["w"] * 0.5
					wl(BOARDS, axis, sc, u0 - fw - sw, u0 - fw - 0.02, b + 0.02, t - 0.02, 0.06, shut, false)
					wl(BOARDS, axis, sc, u1 + fw + 0.02, u1 + fw + sw, b + 0.02, t - 0.02, 0.06, shut, false)

	# Four walls of a w x d box from y0 to y1; ops: side -> openings.
	func shell(m: int, w: float, d: float, y0: float, y1: float, ops: Dictionary, col: Color, trim: Color, shut = null, collide := true, th := T, do_frames := true, frame_mat := TIMBER) -> void:
		var hw := w * 0.5
		var hd := d * 0.5
		if not do_frames:
			# (Ted, Nov 26, still flickering at the tops and bottoms: a cornice band's inside face lay exactly
			# on the wall's inside face. Every band and plinth is now a touch thicker, so its inside stands
			# just proud of the wall.)
			th += 0.02
		if not do_frames and not ops.is_empty():
			# a plinth round the foot of the walls, cut for the same doors: its cut faces would lie in the
			# very planes of the wall's own and flicker, so its openings are a touch wider (Nov 26)
			var wider := {}
			for side in ops:
				wider[side] = (ops[side] as Array).map(func(o):
					var o2: Dictionary = o.duplicate()
					o2["w"] = o2["w"] + 0.03
					if o2["b"] <= y0 + FLOOR + 0.01:
						o2["b"] = y0 - 1.0   # a doorway: no plinth step of its own, its top was in the wall's threshold's plane
						# ...and it runs 2 mm into the door frame's jamb (0.14 wide): ending in its very side face put
						# the two in one plane (Ted, Nov 26), and ending short left a gap (Ted, Dec 7: "baseboards must
						# reach the doorframe")
						if o2["k"] != "hole":
							o2["w"] = o.get("cased", o["w"] + 2.0 * 0.138)   # ("cased": house_kit.gd bands)
					return o2)
			ops = wider
		var f: Array = ops.get("front", [])
		var bk: Array = ops.get("back", [])
		var r: Array = ops.get("right", [])
		var l: Array = ops.get("left", [])
		wall(m, 0, hd - th * 0.5, -hw, hw, y0, y1, th, f, col, collide)
		wall(m, 0, -hd + th * 0.5, -hw, hw, y0, y1, th, bk, col, collide)
		# (looks-only shells: the side walls stop a hair short of the front and back ones, which grow 4 mm
		# through their thickness and would overlap them in one plane at the corners)
		var e := 0.0 if collide else 0.006
		wall(m, 1, hw - th * 0.5, -hd + th + e, hd - th - e, y0, y1, th, r, col, collide)
		wall(m, 1, -hw + th * 0.5, -hd + th + e, hd - th - e, y0, y1, th, l, col, collide)
		if do_frames:
			frames(0, hd - th * 0.5, 1.0, th, f, trim, shut, frame_mat)
			frames(0, -hd + th * 0.5, -1.0, th, bk, trim, shut, frame_mat)
			frames(1, hw - th * 0.5, 1.0, th, r, trim, shut, frame_mat)
			frames(1, -hw + th * 0.5, -1.0, th, l, trim, shut, frame_mat)

	# Two sloped roof slabs. along_z: ridge runs along Z (else along X).
	# w x d = wall footprint, h = eave height. Returns the ridge height.
	func gable_roof(m: int, w: float, d: float, h: float, pitch: float, oh: float, th: float, col: Color, cap: Color, along_z := false) -> float:
		var R := Vector3.BACK if along_z else Vector3.RIGHT
		var A := Vector3.RIGHT if along_z else Vector3.BACK
		var length := (d if along_z else w) + 2.0 * oh
		var half := (w if along_z else d) * 0.5
		var ridge := h + half * pitch
		for sg in [-1.0, 1.0]:
			var e: Vector3 = A * sg * (half + oh) + Vector3.UP * (h - oh * pitch)
			var r := Vector3.UP * ridge
			var dir := (r - e).normalized()
			var nrm := R.cross(dir)
			if nrm.y < 0.0:
				nrm = -nrm
			var bas := Basis(R, nrm, R.cross(nrm))
			var L := e.distance_to(r) + th * pitch * 0.5
			var cc: Vector3 = (e + r) * 0.5 + nrm * th * 0.5 + dir * th * pitch * 0.25
			# (the two slabs cross at the ridge, and their ends were in one plane there: one is a hair shorter)
			box(m, cc, Vector3(length - (0.008 if sg < 0.0 else 0.0), th, L), col, true, bas)
		var cs := Vector3(0.36, 0.22, length + 0.04) if along_z else Vector3(length + 0.04, 0.22, 0.36)
		# (it was looks only, standing 13 to 29 cm over the slabs, and a hatchet lying on it sank out of sight with its
		# handle poking out: Ted, Dec 19. Solid to its top now, and down into the slabs: as a box of its own, a flat
		# thing sliding up the roof jammed in the crack under its edge.)
		var cy := ridge + th / cos(atan(pitch)) + 0.02
		box(TRIM, Vector3(0, cy, 0), cs, cap, false)
		solid(Vector3(-cs.x * 0.5, ridge + 0.02, -cs.z * 0.5), Vector3(cs.x * 0.5, cy + 0.11, cs.z * 0.5))
		return ridge

	# Triangular gable wall between eave h and ridge, thickness along R between r0..r1.
	func gable(m: int, along_z: bool, r0: float, r1: float, half: float, h: float, ridge: float, col: Color) -> void:
		var pts: Array = []
		for r in [r0, r1]:
			var a: Vector3
			var b: Vector3
			var t: Vector3
			if along_z:
				a = Vector3(-half, h, r)
				b = Vector3(half, h, r)
				t = Vector3(0, ridge, r)
			else:
				a = Vector3(r, h, -half)
				b = Vector3(r, h, half)
				t = Vector3(r, ridge, 0)
			pts.append_array([a, b, t])
		var R := Vector3.BACK if along_z else Vector3.RIGHT
		var sgn := 1.0 if r1 > r0 else -1.0
		tri(m, pts[0], pts[1], pts[2], -R * sgn, col)
		tri(m, pts[3], pts[4], pts[5], R * sgn, col)
		var sh := ConvexPolygonShape3D.new()
		sh.points = PackedVector3Array(pts)
		shapes.append([sh, Transform3D()])

	# Straight stairs: n steps of `rise` x `run`, solid down to y0, in an x band,
	# climbing from z_start towards -Z (dir = -1) or +Z (dir = 1).
	func stairs(m: int, x0: float, x1: float, z_start: float, dir: float, y0: float, rise: float, run: float, n: int, col: Color, nose: Color) -> void:
		for i in range(1, n + 1):
			var za := z_start + dir * run * (i - 1)
			var zb := z_start + dir * run * i
			var top := y0 + rise * i
			ab(m, Vector3(x0, y0, za), Vector3(x1, top, zb), col, true)
			ab(TIMBER, Vector3(x0, top - 0.05, za + dir * (run - 0.06)), Vector3(x1, top + 0.012, zb + dir * 0.03), nose, false)

	# A simple railing: posts + top rail (visual), one thin collision box.
	# (skip_end: another rail's corner post is already there; two posts in one spot flicker, Nov 26)
	func rail(p0: Vector3, p1: Vector3, h: float, col: Color, skip_end := false) -> void:
		var d := p1 - p0
		var len := d.length()
		var n := maxi(2, int(len / 0.6) + 1)
		for i in n:
			if skip_end and i == n - 1:
				continue
			var p := p0 + d * (float(i) / (n - 1))
			ab(TIMBER, p + Vector3(-0.05, 0, -0.05), p + Vector3(0.05, h, 0.05), col, false)
		var a := p0.min(p1)
		var b := p0.max(p1)
		var dy := 0.0
		if skip_end:   # (and its rails end inside the other rail's, a touch lower, not flush with its faces)
			var cut := d.normalized() * 0.07
			a = (p0).min(p1 - cut)
			b = (p0).max(p1 - cut)
			dy = -0.012
		a.y += dy
		b.y += dy
		var wt := 0.064 if skip_end else 0.07   # (slimmer too, so its sides aren't flush with the other's end)
		var wm := 0.034 if skip_end else 0.04
		ab(TIMBER, a + Vector3(-wt, h - 0.08, -wt), b + Vector3(wt, h + 0.04, wt), col, false)
		ab(TIMBER, a + Vector3(-wm, h * 0.45, -wm), b + Vector3(wm, h * 0.45 + 0.06, wm), col, false)
		var cc := (a + b) * 0.5 + Vector3(0, h * 0.5, 0)
		cbox(cc, (b - a) + Vector3(0.12, h + 0.04, 0.12))


# ---------------------------------------------------------------- palettes

const COTTAGE_WALL := ["#f1dfb0", "#a9c8dc", "#eeb5ae", "#b9d29a"]
const COTTAGE_ROOF := ["#c4583a", "#4f5f80", "#9b6b3c", "#4c7a5a"]
const COTTAGE_SHUT := ["#4f8f5a", "#c0463c", "#3f6fb0", "#e0b040"]
const WOOD_DARK := "#6b4428"
const WOOD := "#9a6a40"
const WHITE_TRIM := "#ece6da"
const STONE_GREY := "#9a9690"

const TOWN_WALL := ["#c0503e", "#e2924c", "#6f84a6", "#4f9a92"]
const TOWN_TRIM := ["#ece6da", "#f3ead6", "#e9e4dc", "#f1e8cf"]
const TOWN_DOOR := ["#3d6f9e", "#7b3b2e", "#c9a03c", "#8a3f6e"]

const SHOP_WALL := ["#7e8fb0", "#e9d3a0", "#d98a7a", "#8cc0a0"]
const SHOP_AWN := ["#2f9a7e", "#c8443a", "#3a68b8", "#8a4fb0"]

const BARN_WALL := ["#b4402f", "#8d8a82", "#6e4a30", "#4f74a0"]
const BARN_ROOF := ["#4a4c52", "#5f7a54", "#8a4a30", "#5a4636"]

const CHAPEL_WALL := ["#bdb6aa", "#d8c49a", "#9faa98", "#8a8894"]
const CHAPEL_ROOF := ["#4a5266", "#7a4a3c", "#3f5a52", "#5a4a6a"]

const GATE_IRON := ["#26262b", "#2c4636", "#5a3826", "#1d1d21"]
const GATE_STONE := ["#a8a49c", "#c4b08a", "#8d968a", "#77726c"]
const GATE_TIP := ["#26262b", "#2c4636", "#5a3826", "#d8aa3a"]   # (the last: gilded spear tips)
const RUIN_WALL := ["#a8a296", "#b8a88a", "#8f9690", "#9a8e8a"]


# ---------------------------------------------------------------- kinds

static func _floor(b: Bld, w: float, d: float, mat: int, col: Color) -> void:
	b.ab(mat, Vector3(-w * 0.5 + T, 0.0, -d * 0.5 + T), Vector3(w * 0.5 - T, FLOOR, d * 0.5 - T), col)


static func _step(b: Bld, x: float, z: float, w: float, col: Color) -> void:
	# a low doorstep slab outside a front door (z = front face)
	b.ab(PAVED, Vector3(x - w * 0.5, 0.0, z), Vector3(x + w * 0.5, 0.1, z + 0.55), col)


static func _cottage(b: Bld, look: int) -> void:
	HouseCottage.build(b, look, load("res://scripts/hollow_buildings.gd"))


static func _townhouse(b: Bld, look: int) -> void:
	HouseTownhouse.build(b, look, load("res://scripts/hollow_buildings.gd"))


static func _shop(b: Bld, look: int) -> void:
	HouseShop.build(b, look, load("res://scripts/hollow_buildings.gd"))


static func _barn(b: Bld, look: int) -> void:
	HouseBarn.build(b, look, load("res://scripts/hollow_buildings.gd"))


# A four-sided spike (a spear tip, a pillar's cap): base centre c, half-width hw, height ht, turned by bas.
static func _spike(b: Bld, m: int, c: Vector3, hw: float, ht: float, col: Color, bas := Basis()) -> void:
	var apex := c + bas.y.normalized() * ht
	var x := bas.x.normalized() * hw
	var z := bas.z.normalized() * hw
	var corners := [c - x - z, c + x - z, c + x + z, c - x + z]
	for i in 4:
		var p0: Vector3 = corners[i]
		var p1: Vector3 = corners[(i + 1) % 4]
		var n := (p1 - p0).cross(apex - p0).normalized()
		if n.dot((p0 + p1) * 0.5 - c) < 0.0:
			n = -n
		b.tri(m, p0, p1, apex, n, col)


# Graveyard gates (Ted, Nov 26; his wife's picture: an iron gate hung under a stone arch). Two stone pillars
# with panelled faces and capped tops (or an arch of stones over them), and a pair of wrought-iron gate
# leaves between: stiles, rails, an arched top rail, spear-topped bars, a band of rings, hinges and a latch.
# Shut, they close the way; open, they stand swung back. The way through is 2.2 m wide.
# The graveyard pack's arch (and arch with a gate), rebuilt (refined_graveyard.gd): this gate's stonework, with or
# without the iron leaves, as one mesh.
static func gate_mesh(leaves: bool) -> ArrayMesh:
	var key := "gate_mesh_%s" % leaves
	if _cache.has(key):
		return _cache[key]
	var b := Bld.new()
	_gate(b, 0, true, false, leaves)
	var mesh := ArrayMesh.new()
	var keys: Array = b.sts.keys()
	keys.sort()
	for m in keys:
		var st: SurfaceTool = b.sts[m]
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(m, Graphics.quality <= 0))
	_cache[key] = mesh
	return mesh


static func _gate(b: Bld, look: int, arched: bool, open: bool, leaves := true) -> void:
	var iron := _c(GATE_IRON[look])
	var stone := _c(GATE_STONE[look])
	var tip := _c(GATE_TIP[look])
	# (the arched one is the graveyard pack's Arch gate's size exactly, 3.16 x 3.31 x 0.58 m: Ted's wife, Nov 27)
	var pw := 0.45 if arched else 0.56
	var gap := 3.164 - pw * 2.0 if arched else 2.2
	var ph := 1.57 if arched else 2.2
	var px := gap * 0.5 + pw * 0.5
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * px, 0.0, 0.0)
		var foot := 0.0 if arched else 0.06
		b.ab(STONE, c + Vector3(-pw * 0.5 - foot, 0.0, -pw * 0.5 - foot), c + Vector3(pw * 0.5 + foot, 0.32, pw * 0.5 + foot), stone.darkened(0.12))
		b.ab(STONE, c + Vector3(-pw * 0.5, 0.32, -pw * 0.5), c + Vector3(pw * 0.5, ph, pw * 0.5), stone)
		for sz in [-1.0, 1.0]:   # a sunken panel on the front and back
			b.ab(TRIM, c + Vector3(-0.15, 0.72, sz * pw * 0.5), c + Vector3(0.15, ph - 0.42, sz * (pw * 0.5 + 0.022)), stone.darkened(0.2), false)
		var cap := pw * 0.5 if arched else 0.36   # (arched: flush, so it stays the graveyard arch's size)
		b.ab(STONE, c + Vector3(-cap, ph, -cap), c + Vector3(cap, ph + 0.13, cap), stone.lightened(0.07))
		if not arched:
			b.ab(STONE, c + Vector3(-0.27, ph + 0.13, -0.27), c + Vector3(0.27, ph + 0.2, 0.27), stone.lightened(0.03), false)
			_spike(b, STONE, c + Vector3(0, ph + 0.2, 0), 0.27, 0.34, stone.lightened(0.07))
	if arched:
		# an arch of stones from pillar to pillar, a keystone at the top
		var spring := ph + 0.13
		var r_in := px - 0.05
		var ring := 0.25
		var n := 11
		for i in n:
			var a := PI * (i + 0.5) / n
			var mid := (r_in + ring * 0.5)
			var cc := Vector3(cos(a) * mid, spring + sin(a) * mid, 0.0)
			var key := i == n / 2
			var sz := Vector3(ring + (0.1 if key else 0.0), PI * mid / n * 1.03, 0.5 + 0.03 * (i % 2) + (0.045 if key else 0.0))
			b.box(STONE, cc, sz, stone.darkened(0.04 * (i % 3)), true, Basis(Vector3.BACK, a))
	# the leaves, hung on the pillars' inner faces a little behind the middle; open, they swing back 88 degrees
	if not leaves:
		return
	var lw := gap * 0.5 - 0.06
	for sx in [-1.0, 1.0]:
		var hinge := Vector3(sx * (gap * 0.5 - 0.04), 0.0, -0.16)
		var ang: float = -sx * deg_to_rad(88.0) if open else 0.0
		var u := Basis(Vector3.UP, ang) * Vector3(-sx, 0.0, 0.0)
		var nrm := u.cross(Vector3.UP)
		var bas := Basis(u, Vector3.UP, nrm)
		var at := func(s: float, y: float, off := 0.0) -> Vector3:
			return hinge + u * s + Vector3.UP * y + nrm * off
		var top := func(s: float) -> float:
			return 1.5 + 0.28 * sin(s / lw * PI * 0.5)
		var bar := func(s0: float, y0: float, s1: float, y1: float, th: float, dep: float, col: Color) -> void:
			var a: Vector3 = at.call(s0, y0)
			var c2: Vector3 = at.call(s1, y1)
			var along := (c2 - a)
			var tilt := atan2(y1 - y0, s1 - s0)
			b.box(IRON, (a + c2) * 0.5, Vector3(along.length(), th, dep), col, false, bas * Basis(Vector3.BACK, tilt))
		# stiles: the hinge side and the meeting side, taller, with finials
		for s in [0.025, lw - 0.025]:
			var ht: float = top.call(s) + 0.22
			b.box(IRON, at.call(s, (0.06 + ht) * 0.5), Vector3(0.05, ht - 0.06, 0.05), iron, false, bas)
			_spike(b, IRON, at.call(s, ht), 0.04, 0.16, tip, bas)
		# rails: bottom, middle, the band of rings between, and the arched top rail
		for y in [0.2, 1.0, 1.22]:
			bar.call(0.05, y, lw - 0.05, y, 0.045, 0.04, iron)
		var segs := 6
		for k in segs:
			var s0 := 0.05 + (lw - 0.1) * k / segs
			var s1 := 0.05 + (lw - 0.1) * (k + 1) / segs
			bar.call(s0 - 0.004, top.call(s0), s1 + 0.004, top.call(s1), 0.045, 0.044 + 0.004 * (k % 2), iron)
		# bars, each with a spear tip
		var nb := 6
		for i in nb:
			var s := 0.05 + (lw - 0.1) * (i + 0.5) / nb
			var ht: float = top.call(s) + 0.13
			b.box(IRON, at.call(s, (0.1 + ht) * 0.5), Vector3(0.032, ht - 0.1, 0.032), iron, false, bas)
			_spike(b, IRON, at.call(s, ht), 0.034, 0.13, tip, bas)
		# rings between the bars, in the band
		for i in nb - 1:
			var s := 0.05 + (lw - 0.1) * (i + 1.0) / nb
			var rc: Vector3 = at.call(s, 1.11)
			for k in 8:
				var a := TAU * (k + 0.5) / 8.0
				var p := rc + (u * cos(a) + Vector3.UP * sin(a)) * 0.075
				b.box(IRON, p, Vector3(0.016, 0.062, 0.022 + 0.003 * (k % 2)), iron, false, bas * Basis(Vector3.BACK, a))
		# hinges (pins into the pillar) and, on one leaf, the latch
		for y in [0.45, 1.35]:
			b.ab(IRON, at.call(-0.03, y - 0.06, -0.03), at.call(0.0, y + 0.06, 0.03), iron.lightened(0.05), false)
			b.box(IRON, at.call(0.08, y), Vector3(0.18, 0.05, 0.056), iron, false, bas)
		if sx > 0.0:
			b.box(IRON, at.call(lw - 0.03, 0.95, 0.04), Vector3(0.14, 0.035, 0.02), iron.lightened(0.08), false, bas)
		# what stops you: shut, the whole way; open, each leaf where it stands
		var mid_s := lw * 0.5
		b.cbox(at.call(mid_s, 0.95), Vector3(lw, 1.9, 0.08), bas)


# An open dumpster you can climb into and hide among the bags. Since Nov 28 it is the town's shut dumpster with
# one lid thrown back (Sara: "more in the same style as the other dumpster... one lid up and the other down"):
# the same green, the front and back leaning in toward the bottom, six ribs, the darker lip round the top, black
# plastic lids with two ribs each, fork pockets, casters, rust running down from the lip. The left lid hangs
# down the back from its hinges; the right one is shut (solid: stand on it, or hide under it).
# (Only its solids are here: finish2_b12.gd dumpster() draws it, in these paints. The town's shut one is its twin
# since Dec 27: finish2_b12.gd shut_dumpster(), put together in refined_models.gd _dumpster.)
const DUMPSTER_PAINT := ["#17532d", "#2f4a6a", "#6a3a2a", "#4a4a4a"]


static func _dumpster(b: Bld, _look: int) -> void:
	# (what one sees is finish2_b12.gd dumpster(), put on in make(): dented plate, moulded lids, casters, bags. This is what
	# is solid: the floor, four straight walls round the leaning plates, the shut lid)
	var w := 2.4
	var d := 1.45
	var y0 := 0.2      # its floor (it stands on wheels)
	var top := 1.25
	var t := 0.05
	b.cbox(Vector3(0, y0 - 0.03, 0), Vector3(w, 0.06, d - 0.2))
	for sx in [-1.0, 1.0]:
		b.cbox(Vector3(sx * (w * 0.5 - t * 0.5), (y0 + top) * 0.5, 0), Vector3(t, top - y0, d - 0.06))
	for sz in [-1.0, 1.0]:
		b.cbox(Vector3(0, (y0 + top) * 0.5, sz * (d * 0.5 - 0.06)), Vector3(w, top - y0, 0.08))
	b.cbox(Vector3(w * 0.25, top + 0.1, 0.02), Vector3(w * 0.5 - 0.03, 0.08, d + 0.04), Basis(Vector3.RIGHT, -0.08))
	# (a kind has a mesh of its own: a plate shut away inside the floor; and the size it always had)
	b.ab(PLASTER, Vector3(-1.0, 0.155, -0.5), Vector3(1.0, 0.185, 0.5), _c("#333338"), false)
	b.lo = Vector3(-1.28, 0.0, -0.907)
	b.hi = Vector3(1.28, 1.4494, 0.775)


# A pane of stained glass filling an arched window opening (in the wall's middle): its head a true half round.
# `code` tells the shader what to draw in it: red = which emblem (0..7, over 8), green = which window shape
# (0 a side lancet, 0.25 the east window).
static func _glass_arch(b: Bld, axis: int, c: float, op: Dictionary, code := Color(0, 0, 0)) -> void:
	var r: float = op["w"] * 0.5
	var spring: float = op["t"] - r
	var u: float = op["u"]
	var glass := code.linear_to_srgb()   # (the builder turns colours to linear: this comes out as written)
	if axis == 0:
		b.box(STAINED, Vector3(u, (op["b"] - 0.02 + spring) * 0.5, c), Vector3(2.0 * r + 0.04, spring - op["b"] + 0.02, 0.03), glass, true)
	else:
		b.box(STAINED, Vector3(c, (op["b"] - 0.02 + spring) * 0.5, u), Vector3(0.03, spring - op["b"] + 0.02, 2.0 * r + 0.04), glass, true)
	var rr := r + 0.02
	var n := 20
	for sg: float in [-1.0, 1.0]:
		var nrm := Vector3(0, 0, sg) if axis == 0 else Vector3(sg, 0, 0)
		var at := func(uu: float, y: float) -> Vector3:
			return Vector3(uu, y, c + sg * 0.015) if axis == 0 else Vector3(c + sg * 0.015, y, uu)
		for i in n:
			var a0 := PI * i / n
			var a1 := PI * (i + 1) / n
			b.tri(STAINED, at.call(u, spring), at.call(u + cos(a0) * rr, spring + sin(a0) * rr), at.call(u + cos(a1) * rr, spring + sin(a1) * rr), nrm, glass)
	for k in 3:   # (solid: three slabs under the curve)
		var ya := spring + r * k / 3.0
		var yb := spring + r * (k + 1) / 3.0
		var ext := sqrt(maxf(0.0, r * r - pow((ya + yb) * 0.5 - spring, 2.0)))
		b.cbox(Vector3(u, (ya + yb) * 0.5, c) if axis == 0 else Vector3(c, (ya + yb) * 0.5, u), Vector3(2.0 * ext, yb - ya, 0.03) if axis == 0 else Vector3(0.03, yb - ya, 2.0 * ext))


# A broken-out chapel window: jagged shards of coloured glass left round the edges (no glass in the way), so
# anyone can jump up and through (Ted's wife, Nov 27: "break one or two of the chapel windows so angels and
# demons can enter the structure through them").
static func _broken_window(b: Bld, axis: int, c: float, op: Dictionary, _wall: Color, emblem := 4) -> void:
	# (Ted, Dec 4: every broken window had the same few triangles round its edge. broken_glass.gd: a pane with a
	# hole knocked through it, its own shape. The one on the left is open to angels and demons; the right one's
	# glass leaves room for a demon only.)
	var shard := Color(emblem / 8.0, 0, 1).linear_to_srgb()   # (blue: the shader draws this window's own design on it)
	var both := c < 0.0
	BrokenGlass.pane(b, axis, c, op, STAINED, func(_rng: RandomNumberGenerator) -> Color: return shard,
			{"seed": 11 if both else 23, "both": both, "cx": -0.08, "lean": 0.05, "top": 2.25 if both else 1.6})
	# (Ted, Nov 29: no heaps under them any more: they were masonry, and it is glass that broke. The sill is
	# low enough to jump.)


# The round window in the chapel's front gable: a rose of stained glass (facing +Z).
static func _rose(b: Bld, c: Vector3, r: float) -> void:
	var glass := Color(0, 0.5, 0).linear_to_srgb()   # (green 0.5: the shader draws the rose)
	var n := 32
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		b.tri(STAINED, c, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r, Vector3.BACK, glass)


# Real courses of slate on a gable roof made by Bld.gable_roof with the same numbers (ridge along z): each course
# a long thin slab lying on the roof with its lower edge lifted, so the roof steps down like lapped slates from
# any side and its edge is a saw's (Ted, Nov 29: seen from the end, the roof was a flat sheet with slates drawn
# on it, "weird, unnatural"). Looks only; a course is as deep as one row of the slates the shader draws on it.
static func _slate_courses(b: Bld, w: float, d: float, h: float, pitch: float, oh: float, th: float, col: Color) -> void:
	var half := w * 0.5
	var sl := sqrt(1.0 + pitch * pitch)
	var total := (half + oh) * sl
	var lip := 0.035
	var row := 0.3
	var tilt := atan(lip / row)
	var thick := 0.05
	for sg: float in [-1.0, 1.0]:
		var dir := Vector3(-sg, pitch, 0.0) / sl          # up the slope
		var nrm := Vector3(sg * pitch, 1.0, 0.0) / sl     # out of the roof
		var along := dir * cos(tilt) - nrm * sin(tilt)
		var up := nrm * cos(tilt) + dir * sin(tilt)
		var e := Vector3(sg * (half + oh), h - oh * pitch, 0.0) + nrm * th   # the top of the eave's edge
		var ca := dir.dot(along)
		var base := (e + nrm * lip).dot(along)
		var s0 := (row * ceilf((base - 0.018) / row) + 0.018 - base) / ca
		var starts := [-0.03]
		var sk := s0
		while sk < total - 0.03:
			starts.append(sk)
			sk += row / ca
		for k in starts.size():
			var s: float = starts[k]
			if k == 0 and s0 < 0.06:
				continue
			var reach: float = (s0 + 0.08) if k == 0 else minf(row / ca + 0.06, total - s + 0.02)
			var low: Vector3 = e + dir * s + nrm * lip
			b.box(ROOF, low + along * reach * 0.5 - up * thick * 0.5, Vector3(d + 2.0 * oh + 0.02 + 0.016 * (k % 2), thick, reach), Color(col, 0.5), false, Basis(Vector3.BACK, up, along))


static func _chapel(b: Bld, look: int) -> void:
	var w := 7.0
	var d := 12.0
	var h := 4.4
	var wall := _c(CHAPEL_WALL[look])
	var roof := _c(CHAPEL_ROOF[look])
	var trim := wall.lightened(0.25)
	var wood := _c(WOOD_DARK)
	# (Ted, Nov 29: "all the bricks are kinda the same". Every part has its own stone now: coursed limestone
	# walls, a marble floor laid on the diagonal, big dressed blocks for the buttresses and the tower, a dark
	# moulded plinth for a baseboard, plain flags on the dais, white marble for the altar.)
	var dressed := wall.lightened(0.5)    # (Ted's second look: "a little more white")
	var plinth := wall.darkened(0.2)
	var marble := _c("#f1ede4")
	var gold := _c("#e8c050")
	b.true_arch = true
	var ops := {
		"front": [_op(0.0, 2.0, FLOOR, 3.4, "arch")],
		"back": [_op(0.0, 1.8, 1.45, 4.05, "arch")],
		# (two are broken out, down to a low sill, so you can climb in: Ted's wife, Nov 27)
		"left": [_op(-3.5, 0.9, 1.4, 3.4, "arch"), _op(0.0, 0.9, 0.75, 3.4, "arch"), _op(3.5, 0.9, 1.4, 3.4, "arch")],
		"right": [_op(-3.5, 0.9, 1.4, 3.4, "arch"), _op(0.0, 0.9, 1.4, 3.4, "arch"), _op(3.5, 0.9, 0.75, 3.4, "arch")],
	}
	b.shell(ASHLAR, w, d, 0.0, h, ops, wall, trim, null, true, T, true, CARVED)   # (stone frames: no grain)
	b.shell(DRESSED, w + 0.14, d + 0.14, 0.0, 0.5, ops, plinth, trim, null, false, T + 0.14, false)
	b.shell(CARVED, w + 0.08, d + 0.08, 0.51, 0.58, ops, plinth.lightened(0.2), trim, null, false, T + 0.08, false)   # (its moulded top)
	_floor(b, w, d, CHECKER, _c("#e6dfd0"))
	var ridge := b.gable_roof(ROOF, w, d, h, 1.15, 0.35, 0.22, roof, roof.darkened(0.3), true)
	_slate_courses(b, w, d, h, 1.15, 0.35, 0.22, roof)
	for sz in [-1.0, 1.0]:
		b.gable(ASHLAR, true, sz * (d * 0.5 - T), sz * d * 0.5, w * 0.5, h, ridge, wall)
	# round window on the front gable (its moulded ring and tracery: chapel_dress.gd)
	var gy := h + 1.2
	_rose(b, Vector3(0.0, gy, d * 0.5 + 0.012), 0.47)
	# stained glass in the arched windows (Ted, Nov 26)
	var glass_n := 0
	for side in ["left", "right", "back"]:
		var axis := 1 if side in ["left", "right"] else 0
		var c: float = (-1.0 if side in ["left", "back"] else 1.0) * ((w if axis == 1 else d) * 0.5 - T * 0.5)
		for op in ops[side]:
			if op["b"] < 1.0:
				_broken_window(b, axis, c, op, wall, 4 if side == "left" else 0)   # (the moon; a star)
			else:
				# (each whole window its own emblem: star, sun, wings, flame; the east window wings under a halo)
				_glass_arch(b, axis, c, op, Color(5.0 / 8.0, 0.25, 0.0) if side == "back" else Color(glass_n / 8.0, 0.0, 0.0))
				glass_n += 1
	# Buttresses: chapel_buttress.gd (Ted, Nov 29, third look: reworked there).
	ChapelButtress.build(b, w, h, plinth, dressed, trim)
	# ---- the bell tower (Ted, Nov 29: the cote "looks out of place... beef that up a little, while keeping it
	# looking natural and supported"). It was two thin piers and a lintel standing on the ridge. Now it is the
	# top of a tower that starts at the ground: two pilasters up the front either side of the door, corbelled
	# in under a solid stage that comes up through the roof, the belfry on that (thick piers, the same opening
	# the bell needs to swing in, a deep lintel), a stone gable and its own slate roof, a gilded cross.
	var tz0 := d * 0.5 - 0.8     # the tower's back
	var tz1 := d * 0.5 + 0.4     # ...and its front, proud of the wall
	var bz := (tz0 + tz1) * 0.5
	var tw := 1.6                # half its width
	# (the belfry's floor: over the roof's ridge and its cap now. It was under them, and the roof's peak came
	# up through the floor into the belfry: Ted, Nov 29)
	var stage := ridge + 0.5
	for sx in [-1.0, 1.0]:
		b.ab(DRESSED, Vector3(sx * 1.2, 0.0, d * 0.5 - 0.02), Vector3(sx * (tw - 0.02), 2.9, tz1 + 0.14), dressed)
		b.ab(DRESSED, Vector3(sx * 1.2, 2.9, d * 0.5 - 0.02), Vector3(sx * (tw - 0.02), 6.78, tz1 - 0.02), dressed)
		b.box(CARVED, Vector3(sx * 1.39, 2.96, tz1 + 0.07), Vector3(0.42, 0.07, 0.3), trim, false, Basis(Vector3(1, 0, 0), 0.6))
		# (corbels stepping in under the stage)
		b.ab(CARVED, Vector3(sx * 0.98, 6.2, d * 0.5 + 0.01), Vector3(sx * 1.22, 6.42, tz1 - 0.1), trim, false)
		b.ab(CARVED, Vector3(sx * 0.76, 6.42, d * 0.5 + 0.02), Vector3(sx * 1.24, 6.62, tz1 - 0.07), trim, false)
	b.ab(DRESSED, Vector3(-1.26, 6.62, d * 0.5 + 0.03), Vector3(1.26, 6.78, tz1 - 0.04), dressed, false)
	b.ab(DRESSED, Vector3(-tw, 6.78, tz0), Vector3(tw, stage, tz1), dressed)
	# (the string course is the belfry's floor and the ledge round it. Solid: Ted, Dec 19, as a hatchet his sister "fell
	# through the little roof piece, right under the bell": you lay 14 cm down inside it, slid on under the piers'
	# feet, or dropped through the ledge outside the tower's walls)
	b.ab_solid(CARVED, Vector3(-tw - 0.1, stage, tz0 - 0.1), Vector3(tw + 0.1, stage + 0.14, tz1 + 0.1), trim)
	var by := stage + 0.14
	for sx in [-1.0, 1.0]:
		b.ab(DRESSED, Vector3(sx * 0.78, by, tz0 + 0.08), Vector3(sx * (tw - 0.1), by + 2.9, tz1 - 0.08), dressed)
		# (a corbel in each top corner of the opening, under the lintel, clear of the bell)
		b.ab(CARVED, Vector3(sx * 0.6, by + 2.66, tz0 + 0.14), Vector3(sx * 0.8, by + 2.9, tz1 - 0.14), trim, false)
		b.ab(CARVED, Vector3(sx * 0.68, by + 2.42, tz0 + 0.18), Vector3(sx * 0.82, by + 2.66, tz1 - 0.18), trim, false)
	b.ab(DRESSED, Vector3(-tw + 0.1, by + 2.9, tz0 + 0.08), Vector3(tw - 0.1, by + 3.3, tz1 - 0.08), dressed)
	b.ab_solid(CARVED, Vector3(-tw - 0.06, by + 3.3, tz0 - 0.06), Vector3(tw + 0.06, by + 3.42, tz1 + 0.06), trim)   # cornice
	b.marks["bell"] = Vector3(0.0, by + 2.8, bz)   # (the golden bell hangs here: chapel_bell.gd)
	var te := by + 3.42
	var tslope := 0.72
	var tridge := te + tw * tan(tslope)
	b.gable(DRESSED, true, tz0 + 0.02, tz1 - 0.02, tw, te, tridge, dressed)
	for sx in [-1.0, 1.0]:
		var e := Vector3(sx * (tw + 0.22), te - 0.22 * tan(tslope), bz)
		var r := Vector3(0.0, tridge, bz)
		b.box(ROOF, (e + r) * 0.5 + Vector3(sx * sin(tslope), cos(tslope), 0.0) * 0.07, Vector3(e.distance_to(r) + 0.1, 0.14, tz1 - tz0 + 0.36 + 0.01 * sx), roof, true,
				Basis(Vector3(0, 0, 1), -sx * tslope))
	b.ab_solid(TRIM, Vector3(-0.13, tridge + 0.02, tz0 - 0.2), Vector3(0.13, tridge + 0.17, tz1 + 0.2), roof.darkened(0.3))
	b.ab(CARVED, Vector3(-0.16, tridge + 0.17, bz - 0.16), Vector3(0.16, tridge + 0.3, bz + 0.16), trim, false)
	# (the finial, a golden halo round an eight-pointed star on a spike, is drawn by chapel_dress.gd; the chapel
	# is as tall as it was with it)
	b.hi.y = maxf(b.hi.y, 15.34608)
	# The doorway is a true round arch now (Bld.true_arch), so it needs no lining to hide the wall's steps.
	# The doors (Ted, Nov 29: they "would open outward, not inward, they need fancy hinges and handles, and they
	# need to be rounded at the top"; Dec 7: hung right, through DoorKit): an oak frame in the arch and a pair of
	# arched leaves propped open into the porch, all chapel_dress.gd's (`door()`). Here, what you bump into.
	ChapelDress.collide_door(b)
	# The sanctuary (Ted, Nov 29: the raised floor "stands out as kinda shitty, and it's in the highlight area"):
	# two steps of white marble edged in gold, the upper one inlaid (SANCT draws it: a halo and star on lapis,
	# wings either side, gold lines round it).
	var dy := FLOOR + 0.18
	b.ab(SANCT, Vector3(-w * 0.5 + T, FLOOR, -d * 0.5 + T), Vector3(w * 0.5 - T, FLOOR + 0.09, -2.7), marble)
	b.ab(SANCT, Vector3(-w * 0.5 + T, FLOOR + 0.09, -d * 0.5 + T), Vector3(w * 0.5 - T, dy, -3.0), marble)
	b.ab(GOLD, Vector3(-w * 0.5 + T + 0.05, FLOOR + 0.06, -2.71), Vector3(w * 0.5 - T - 0.05, FLOOR + 0.09, -2.69), gold, false)
	b.ab(GOLD, Vector3(-w * 0.5 + T + 0.05, dy - 0.03, -3.01), Vector3(w * 0.5 - T - 0.05, dy, -2.99), gold, false)
	# the altar: a stepped base, a panelled body, a moulding, and the mensa: a slab of white marble, veined,
	# a gold line let into it all round (Ted, Nov 29: "I like it being white, but a little texture")
	b.ab(DRESSED, Vector3(-1.02, dy, -5.0), Vector3(1.02, dy + 0.12, -4.2), dressed, false)
	b.ab(MARBLE, Vector3(-0.9, dy, -4.92), Vector3(0.9, dy + 0.9, -4.28), marble.darkened(0.12))
	for px in [-0.6, 0.0, 0.6]:   # (three raised panels on the back and one on each end)
		b.ab(MARBLE, Vector3(px - 0.24, dy + 0.22, -4.95), Vector3(px + 0.24, dy + 0.78, -4.92), marble.darkened(0.05), false)
	for sx in [-1.0, 1.0]:
		b.ab(MARBLE, Vector3(sx * 0.9, dy + 0.22, -4.82), Vector3(sx * 0.93, dy + 0.78, -4.38), marble.darkened(0.05), false)
	b.ab(MARBLE, Vector3(-0.96, dy + 0.9, -4.98), Vector3(0.96, dy + 0.96, -4.22), marble.darkened(0.08), false)
	b.ab(MARBLE, Vector3(-1.05, dy + 0.96, -5.03), Vector3(1.05, dy + 1.03, -4.17), marble)
	var top := dy + 1.03
	for sz in [-1.0, 1.0]:
		b.ab(GOLD, Vector3(-0.97, top - 0.004, -4.6 + sz * 0.35 - 0.012), Vector3(0.97, top + 0.004, -4.6 + sz * 0.35 + 0.012), gold, false, Vector3.ZERO)
	for sx in [-1.0, 1.0]:
		b.ab(GOLD, Vector3(sx * 0.97 - 0.012, top - 0.004, -4.6 - 0.338), Vector3(sx * 0.97 + 0.012, top + 0.0045, -4.6 + 0.338), gold, false, Vector3.ZERO)
	# the frontal: a runner over the mensa and down the front (FRONTAL draws the wings and the cross on the
	# fall; its bottom is cut in three points, a gold tassel on each)
	var fz := -4.155
	var cloth := _c("#16205a")
	var ry := top + 0.012
	b.quad(FRONTAL, Vector3(-0.72, ry, -5.03), Vector3(0.72, ry, -5.03), Vector3(0.72, ry, fz), Vector3(-0.72, ry, fz), Vector3.UP, cloth)
	b.quad(FRONTAL, Vector3(-0.72, ry, -5.042), Vector3(0.72, ry, -5.042), Vector3(0.72, top - 0.12, -5.042), Vector3(-0.72, top - 0.12, -5.042), Vector3.FORWARD, cloth)
	# its edges closed down to the mensa (the 12 mm under it, and the slits behind the falls, showed the cloth's
	# back from the side and from below: Dec 9 sweep)
	for sx in [-1.0, 1.0]:
		b.quad(FRONTAL, Vector3(sx * 0.72, top, -5.042), Vector3(sx * 0.72, ry, -5.042), Vector3(sx * 0.72, ry, fz), Vector3(sx * 0.72, top, fz), Vector3(sx, 0, 0), cloth)
	b.quad(FRONTAL, Vector3(-0.72, top, -4.17), Vector3(0.72, top, -4.17), Vector3(0.72, top, fz), Vector3(-0.72, top, fz), Vector3.DOWN, cloth)
	b.quad(FRONTAL, Vector3(-0.72, top, -5.042), Vector3(0.72, top, -5.042), Vector3(0.72, top, -5.03), Vector3(-0.72, top, -5.03), Vector3.DOWN, cloth)
	var hem := dy + 0.34
	for face in [1.0, -1.0]:
		var zz: float = fz - (0.0 if face > 0.0 else 0.006)
		var nn := Vector3(0, 0, face)
		b.quad(FRONTAL, Vector3(-0.72, ry, zz), Vector3(0.72, ry, zz), Vector3(0.72, hem, zz), Vector3(-0.72, hem, zz), nn, cloth)
		for k in 3:
			var x0 := -0.72 + 0.48 * k
			b.tri(FRONTAL, Vector3(x0, hem, zz), Vector3(x0 + 0.48, hem, zz), Vector3(x0 + 0.24, hem - 0.17, zz), nn, cloth)
	for k in 3:
		var tx := -0.48 + 0.48 * k
		b.box(GOLD, Vector3(tx, hem - 0.2, fz - 0.003), Vector3(0.03, 0.09, 0.03), gold, false)
	# (the relic on the altar: chapel_dress.gd)
	# pews
	for z in [2.6, 1.3, 0.0, -1.3]:
		for sx in [-1.0, 1.0]:
			var x0: float = sx * 0.85
			var x1: float = sx * 3.0
			# (what you sit on and bump into; drawn, shaped ends and all, by finish2_b14.gd, Dec 24)
			b.solid(Vector3(minf(x0, x1), FLOOR + 0.4, z - 0.25), Vector3(maxf(x0, x1), FLOOR + 0.48, z + 0.25))
			b.solid(Vector3(minf(x0, x1), FLOOR + 0.48, z + 0.2), Vector3(maxf(x0, x1), FLOOR + 1.0, z + 0.28))
	# The roof's timbers: four trusses, in line with the buttresses and clear of the windows. Each is a tie beam
	# on a stone corbel and a knee brace at either wall (Ted, Nov 29: the beams "just sort of end there"), a
	# king post up to the ridge, a rafter under each slope and a strut from the post's foot to each rafter.
	var hx := w * 0.5 - T
	var drop := 0.2 * sqrt(1.0 + 1.15 * 1.15)
	# (Ted's second look: the rafters and braces "don't actually connect to the walls". A wall plate runs along
	# the top of each side wall now and every rafter's foot is let into it; under each tie beam a wall post
	# stands on a three-stepped corbel, and the brace springs from the post. A ridge beam ties the king posts.)
	for sx in [-1.0, 1.0]:
		_timber(b, Vector3(sx * (hx + 0.03), h - 0.01, -d * 0.5 + T + 0.01), Vector3(sx * (hx - 0.17), h + 0.15, d * 0.5 - T - 0.01), wood.darkened(0.1), true)
	_timber(b, Vector3(-0.07, ridge - 0.64, -4.72), Vector3(0.07, ridge - 0.48, 4.72), wood.darkened(0.05), true)
	for z in [-4.6, -1.75, 1.75, 4.6]:
		b.ab_solid(TIMBER, Vector3(-hx, h - 0.25, z - 0.12), Vector3(hx, h - 0.02, z + 0.12), wood)
		_timber(b, Vector3(-0.08, h - 0.016, z - 0.08), Vector3(0.08, ridge - 0.34, z + 0.08), wood, true)
		for sx in [-1.0, 1.0]:
			_knee(b, Vector3(sx * hx, h - 0.254, z), Vector3(-sx, 0, 0), wood, trim, 0.6, 0, CARVED)
			_timber(b, Vector3(sx * (hx + 0.015), h - 0.254 - 0.6, z - 0.066), Vector3(sx * (hx - 0.12), h - 0.25, z + 0.066), wood.darkened(0.06), true)
			b.ab(CARVED, Vector3(sx * hx, h - 0.254 - 1.02, z - 0.09), Vector3(sx * (hx - 0.09), h - 0.254 - 0.9, z + 0.09), trim.darkened(0.14), false)
			_beam(b, Vector3(sx * (hx - 0.02), ridge - 1.15 * (hx - 0.02) - drop, z), Vector3(sx * 0.02, ridge - 1.15 * 0.02 - drop, z), wood, Vector2(0.14 if sx > 0.0 else 0.132, 0.15))   # (the pair cross at the ridge: not one width)
			_beam(b, Vector3(sx * 0.07, h + 0.12, z), Vector3(sx * 1.55, ridge - 1.15 * 1.55 - drop - 0.02, z), wood, Vector2(0.1 if sx > 0.0 else 0.092, 0.11))
	# (hung from the ridge beam, a chandelier over the nave and the Star before the altar: chapel_dress.gd)
	# ---- hangings (Ted, Nov 29: "the walls look really barren inside... paintings or tapestries") ----
	# One in each bay of the side walls, under the corbel, and a tall banner either side of the east window.
	var cloths := [_c("#1c2c78"), _c("#4a1c66")]
	for sx in [-1.0, 1.0]:
		for z in [-1.75, 1.75]:
			var tx2: float = sx * (hx - 0.035)
			var tn := Vector3(-sx, 0, 0)
			var tcol: Color = cloths[0] if sx * z > 0.0 else cloths[1]
			b.quad(TAPESTRY, Vector3(tx2, 3.05, z - 0.65), Vector3(tx2, 3.05, z + 0.65), Vector3(tx2, 1.2, z + 0.65), Vector3(tx2, 1.2, z - 0.65), tn, tcol)
			b.ab(GOLD, Vector3(sx * (hx - 0.02), 3.04, z - 0.74), Vector3(sx * (hx - 0.07), 3.09, z + 0.74), gold, false)
			b.ab(GOLD, Vector3(sx * (hx - 0.025), 1.14, z - 0.65), Vector3(sx * (hx - 0.045), 1.2, z + 0.65), gold.darkened(0.1), false)
	var zb := -d * 0.5 + T + 0.035
	for sx in [-1.0, 1.0]:
		var cx: float = sx * 2.2
		b.quad(TAPESTRY, Vector3(cx - 0.45, 3.9, zb), Vector3(cx + 0.45, 3.9, zb), Vector3(cx + 0.45, 1.5, zb), Vector3(cx - 0.45, 1.5, zb), Vector3.BACK, _c("#0e4a4e"))
		b.ab(GOLD, Vector3(cx - 0.54, 3.89, zb - 0.015), Vector3(cx + 0.54, 3.94, zb + 0.035), gold, false)
		b.ab(GOLD, Vector3(cx - 0.45, 1.44, zb - 0.01), Vector3(cx + 0.45, 1.5, zb + 0.01), gold.darkened(0.1), false)
	# ---- the font (Ted, Nov 29: "a basin of blessed water, maybe flowing") ----
	# By the door on the left: water runs from a golden spout under a halo on a marble slab into a marble basin.
	var fx := -hx
	var wz := 4.85
	# (its halo and spout: chapel_dress.gd; slab, basin, stem and water: finish2_b14.gd, Dec 24)
	b.cbox(Vector3(fx + 0.4, 0.62, wz), Vector3(0.66, 0.94, 0.84))
	# ---- the statue (Ted, Dec 1: "something fun in the 'empty' corner across from the water basin... a statue
	# or other sculpture"). Across the door from the font: a marble plinth, a gold band round it; the gilded
	# angel that stands on it is chapel_dress.gd's.
	var px2: float = ChapelDress.STATUE.x
	b.ab(DRESSED, Vector3(px2 - 0.36, FLOOR, wz - 0.36), Vector3(px2 + 0.36, FLOOR + 0.1, wz + 0.36), dressed, false)
	b.ab(MARBLE, Vector3(px2 - 0.3, FLOOR + 0.1, wz - 0.3), Vector3(px2 + 0.3, FLOOR + 0.2, wz + 0.3), marble, false)
	b.ab(MARBLE, Vector3(px2 - 0.24, FLOOR + 0.2, wz - 0.24), Vector3(px2 + 0.24, 0.92, wz + 0.24), marble.darkened(0.1), false)
	b.ab(GOLD, Vector3(px2 - 0.247, 0.84, wz - 0.247), Vector3(px2 + 0.247, 0.87, wz + 0.247), gold, false)
	b.ab(MARBLE, Vector3(px2 - 0.3, 0.92, wz - 0.3), Vector3(px2 + 0.3, ChapelDress.STATUE.y, wz + 0.3), marble, false)
	b.cbox(Vector3(px2, 1.15, wz), Vector3(0.72, 2.0, 0.72))
	_step(b, 0.0, tz1 + 0.14, 2.6, wall.darkened(0.1))
	b.ab(PAVED, Vector3(-1.2, 0.0, d * 0.5), Vector3(1.2, 0.1, tz1 + 0.14), wall.darkened(0.1))   # (the porch floor between the pilasters)


# The demons' answer to the chapel (Sara, Nov 28: "Please create a demon den... enterable by players"). Reworked
# Nov 29 to Ted's fifteen notes and moved to demon_den.gd: its build() draws the shell here (walls, roof, floor,
# windows, and a box to bump into for each piece of furniture) and its dress(), called from make(), adds the
# horns, fangs, spikes, furniture, fire and smoke as extra nodes.
static func _den(b: Bld, look: int) -> void:
	DemonDen.build(b, look)   # (reworked Nov 29, Ted's fifteen notes: demon_den.gd)


# (worked over Dec 1: ruin_house.gd)
static func _ruin(b: Bld, look: int) -> void:
	RuinHouse.build(b, look)
