# Creative's menus, as data (Ted, RL 27, Dec 18: "The Creative menu could use a thorough overhaul"). editor.gd builds
# the widgets; everything here is plain lists, so tests can check it without a window.
#   - The palette (left): each category's entries sorted A to Z, and the variants of one thing (plain / Heavenly /
#     Hellish Blacksmith, the three small fountains...) folded into one row that opens a fly-out to its right ("hover
#     over Blacksmith, and then the 3 options would pop up"). A search still lists every variant on its own.
#   - The right-hand pickers: a ground block's Kind (grass, paving, edgings, tall hedges, world borders...) and an
#     effect's kind, in groups a person would look under ("the drop-down list shows like everything we have, and it's
#     damn near impossible to find what you're looking for").
# (No class_name: editor.gd and the tests preload it.)
extends RefCounted

const HolyHouses = preload("res://scripts/holy_houses.gd")

# ---- the palette ----

# A to Z the way a person reads it: case ignored, numbers in order (Town building A..H, Cabin log 1, 2, 3, 4, 6).
static func before(a: String, b: String) -> bool:
	return _key(a).naturalnocasecmp_to(_key(b)) < 0


static func _key(s: String) -> String:
	return s.strip_edges().trim_prefix("★").trim_prefix("*").strip_edges()


# Hand-made families: kind -> the family's name. (The Heavenly / Hellish houses are worked out from holy_houses.gd.)
const FAMILIES := {
	"building:fountain_small_neutral": "Fountain, small", "building:fountain_small_holy": "Fountain, small",
	"building:fountain_small_evil": "Fountain, small",
	"building:fountain_medium_neutral": "Fountain, medium", "building:fountain_medium_holy": "Fountain, medium",
	"building:fountain_medium_evil": "Fountain, medium",
	"building:fountain_large_neutral": "Fountain, large", "building:fountain_large_holy": "Fountain, large",
	"building:fountain_large_evil": "Fountain, large",
	"model:city/car_bus": "School Bus", "model:city/car_bus_angel": "School Bus", "model:city/car_bus_demon": "School Bus",
	"model:city/streetlight": "Street light", "building:holy_street_lamp": "Street light", "building:hell_street_lamp": "Street light",
	"building:holy_sconce": "Wall sconce", "building:hell_sconce": "Wall sconce",
	"building:sconce_modern_updown": "Wall sconce", "building:sconce_modern_globes": "Wall sconce", "building:sconce_modern_shade": "Wall sconce",
	"building:sconce_medieval_torch": "Wall sconce", "building:sconce_medieval_candles": "Wall sconce", "building:sconce_medieval_mirror": "Wall sconce",
	"building:holy_chandelier": "Chandelier", "building:hell_chandelier": "Chandelier",
	"building:holy_path_light": "Path light", "building:hell_path_light": "Path light",
	"ground:hedge_tall": "Tall hedge", "ground:hedge_tall_wild": "Tall hedge", "ground:hedge_tall_autumn": "Tall hedge",
	"ground:hedge_tall_snow": "Tall hedge", "ground:hedge_tall_blossom": "Tall hedge", "ground:hedge_tall_thorn": "Tall hedge",
	"ground:cloud_white": "Cloud (walk-through)", "ground:cloud_sunset": "Cloud (walk-through)", "ground:cloud_storm": "Cloud (walk-through)",
	"ground:foam_falls": "Foam", "ground:foam_suds": "Foam",
	"building:cabin_log_1": "Cabin log", "building:cabin_log_2": "Cabin log", "building:cabin_log_3": "Cabin log",
	"building:cabin_log_4": "Cabin log", "building:cabin_log_6": "Cabin log",
	"building:hoop_wall": "Basketball hoop", "building:hoop_pole": "Basketball hoop",   # (Dec 21: hoops.gd)
	"building:volley_net": "Volleyball net", "building:volley_sand": "Volleyball net", "building:volley_gym": "Volleyball net",   # (Dec 22)
	"building:tennis_court": "Tennis", "building:tennis_net": "Tennis", "building:badminton_court": "Badminton", "building:badminton_net": "Badminton",   # (Dec 25: net_courts.gd)
	"building:pickle_court": "Pickleball", "building:pickle_net": "Pickleball", "building:pong_table": "Table tennis", "building:pong_net": "Table tennis",
	"building:firepit_stone": "Backyard fire pit", "building:firepit_paver": "Backyard fire pit", "building:firepit_bowl": "Backyard fire pit",
	"building:lamp_post_1": "Cast-iron lamp post", "building:lamp_post_2": "Cast-iron lamp post", "building:lamp_post_3": "Cast-iron lamp post", "building:lamp_post_5": "Cast-iron lamp post",
	"prop:sport_beachball": "Beach ball",   # (Dec 24: two more in pool_props.gd)
	"prop:sport_volleyball": "Volleyball", "prop:sport_volleyball_color": "Volleyball",   # (Dec 22)
	"prop:yard_birdhouse_cedar": "Birdhouse", "prop:yard_birdhouse_barn": "Birdhouse", "prop:yard_birdhouse_cottage": "Birdhouse",
	"prop:yard_umbrella_red": "Beach umbrella", "prop:yard_umbrella_blue": "Beach umbrella", "prop:yard_umbrella_yellow": "Beach umbrella", "prop:yard_umbrella_rainbow": "Beach umbrella",
	"prop:yard_chair_black": "Folding chair", "prop:yard_chair_white": "Folding chair", "prop:yard_chair_red": "Folding chair", "prop:yard_chair_blue": "Folding chair",
	"prop:outhouse_prop": "Outhouse", "prop:outhouse_prop_red": "Outhouse", "prop:outhouse_prop_white": "Outhouse", "prop:outhouse_prop_hell": "Outhouse",   # (outhouse.gd PROPS: Dec 23)
	"prop:outhouse_prop_timber": "Outhouse", "prop:outhouse_prop_holy": "Outhouse", "prop:outhouse_prop_garden": "Outhouse", "prop:outhouse_prop_boat": "Outhouse",
	"prop:outhouse_prop_pine": "Outhouse", "prop:outhouse_prop_green": "Outhouse", "prop:outhouse_prop_yellow": "Outhouse", "prop:outhouse_prop_barn": "Outhouse",   # (Dec 24)
	"prop:tool_axe_felling": "Axe", "prop:tool_axe_medieval": "Axe", "prop:tool_axe_maul": "Axe", "prop:tool_axe_block": "Axe",
	"prop:tool_hammer_claw": "Hammer", "prop:tool_hammer_sledge": "Hammer", "prop:tool_hammer_smith": "Hammer", "prop:tool_hammer_mallet": "Hammer",
	"prop:tool_pickaxe": "Pickaxe", "prop:tool_pickaxe_medieval": "Pickaxe", "prop:tool_chisel": "Chisel", "prop:tool_chisel_roll": "Chisel",
	"prop:tool_tongs": "Smith's tongs", "prop:tool_tongs_hot": "Smith's tongs", "prop:tool_tongs_rack": "Smith's tongs",
	"prop:tool_brush": "Paintbrush", "prop:tool_brush_medieval": "Paintbrush", "prop:tool_paint_white": "Paint pot", "prop:tool_paint_red": "Paint pot",
	"prop:tool_saw": "Saw", "prop:tool_saw_bow": "Saw", "prop:tool_spade": "Spade", "prop:tool_spade_medieval": "Spade",
	"prop:tool_drill": "Drill", "prop:tool_drill_brace": "Drill", "prop:tool_box": "Toolbox", "prop:tool_box_medieval": "Toolbox",
	"prop:bookshelf_low_plain": "Bookshelf, low", "prop:bookcase_tall_plain": "Bookcase, tall",
	"prop:bookshelf_low_modern": "Bookshelf, low", "prop:bookcase_tall_modern": "Bookcase, tall",
	"prop:bookshelf_low_medieval": "Bookshelf, low", "prop:bookcase_tall_medieval": "Bookcase, tall",
	"prop:bookshelf_low_holy": "Bookshelf, low", "prop:bookcase_tall_holy": "Bookcase, tall",
	"prop:bookshelf_low_hell": "Bookshelf, low", "prop:bookcase_tall_hell": "Bookcase, tall",
	# (Dec 23: palms.gd, tropical_fruit.gd)
	"building:palm": "Palm tree", "building:palm_curl": "Palm tree", "building:palm_swept": "Palm tree", "building:palm_low": "Palm tree",
	"building:palm_pair": "Palm tree", "building:palm_tall": "Palm tree", "building:palm_young": "Palm tree",
	"building:coconut": "Coconut", "building:fruit_coconut_green": "Coconut", "building:fruit_coconut_brown": "Coconut", "building:fruit_coconut_shelled": "Coconut", "building:fruit_coconut_half": "Coconut", "building:fruit_coconut_green_half": "Coconut",
	"building:fruit_banana": "Banana", "building:fruit_banana_green": "Banana", "building:fruit_banana_hand": "Banana", "building:fruit_banana_hand_green": "Banana",
	"building:fruit_mango": "Mango", "building:fruit_mango_cut": "Mango",
	"prop:fruit_bananas_yellow": "Bunch of bananas", "prop:fruit_bananas_green": "Bunch of bananas",
	"prop:fruit_watermelon": "Watermelon", "prop:fruit_watermelon_cut": "Watermelon", "prop:fruit_watermelon_giant": "Watermelon",
	"prop:tv_flat_stand": "Flat screen TV", "prop:tv_flat_mounted": "Flat screen TV",   # (Dec 25: flat_tv.gd)
	"prop:clock_school_mounted": "Wall clock", "prop:clock_cuckoo_mounted": "Wall clock", "prop:clock_halo_mounted": "Wall clock", "prop:clock_horns_mounted": "Wall clock",   # (Dec 26: clock_props.gd)
	"prop:clock_grandfather": "Standing clock", "prop:clock_mantel": "Standing clock", "prop:clock_castle": "Standing clock", "prop:clock_angel": "Standing clock", "prop:clock_coffin": "Standing clock",
	"prop:toy_chest_blue": "Toy chest", "prop:toy_chest_pink": "Toy chest",   # (Dec 27: toy_props.gd)
	"prop:market_crate_oranges": "Market crate", "prop:market_crate_peppers": "Market crate", "prop:market_crate_corn": "Market crate", "prop:market_crate_eggplants": "Market crate",   # (Dec 27: market_props.gd)
	"prop:rowboat_red": "Little rowing boat", "prop:rowboat_teal": "Little rowing boat", "prop:rowboat_wood": "Little rowing boat", "prop:rowboat_charred": "Little rowing boat",   # (Dec 28: boat_props.gd)
	"building:chandelier_wheel": "Chandelier", "building:ceiling_enamel": "Ceiling lamp", "building:ceiling_globes": "Ceiling lamp",   # (Dec 29: ceiling_lamps.gd)
	"model:village/sign_tavern": "Trade sign", "model:village/sign_cobbler": "Trade sign", "model:village/sign_baker": "Trade sign",   # (Dec 29: village_signs.gd)
	"model:village/sign_smith": "Trade sign", "model:village/sign_locksmith": "Trade sign", "model:village/sign_fishmonger": "Trade sign",
	"model:village/wagon_covered": "Wagon", "model:village/wagon_hay": "Wagon", "model:village/wagon_coach": "Wagon", "model:village/wagon_broken": "Wagon",   # (Dec 29: village_wagons.gd)
	"prop:camera_red": "Instant camera", "prop:camera_teal": "Instant camera", "prop:camera_black": "Instant camera",   # (Dec 28: camera_props.gd)
	"prop:cutout_angel_medieval": "Wooden cutout", "prop:cutout_angel_modern": "Wooden cutout", "prop:cutout_demon_medieval": "Wooden cutout", "prop:cutout_demon_modern": "Wooden cutout",   # (Dec 29: cutout_props.gd)
}


# The family a palette kind belongs to ("" = none): "Blacksmith" for the plain, Heavenly and Hellish blacksmiths.
static func family(kind: String) -> String:
	if FAMILIES.has(kind):
		return FAMILIES[kind]
	if kind.begins_with("prop:lost_"):   # (Dec 26)
		return load("res://scripts/lost_props.gd").family(kind.substr(5))
	if kind.begins_with("prop:pool_"):   # (Dec 24: the list there says)
		return load("res://scripts/pool_props.gd").family(kind.substr(5))
	if kind.begins_with("building:"):
		var k := kind.substr(9)
		if HolyHouses.KINDS.has(k):
			return str(HolyHouses.BASES[HolyHouses.base(k)]["label"])
	for b in HolyHouses.BASES:
		var base: Dictionary = HolyHouses.BASES[b]
		if (base.has("m") and kind == "model:" + str(base["m"])) or (base.has("w") and kind == "building:" + str(base["w"])):
			return str(base["label"])
	return ""


# Where a variant sits in its fly-out: the plain one first, then Heavenly, then Hellish.
static func _variant_rank(kind: String, label: String) -> int:
	var l := label.to_lower()
	if l.begins_with("heavenly") or l.begins_with("angel") or kind.contains("_holy") or kind.contains(":holy_"):
		return 1
	if l.begins_with("hellish") or l.begins_with("demon") or kind.contains("_evil") or kind.contains(":hell_"):
		return 2
	return 0


# One category's rows, A to Z. entries: [label, kind, ...]. A row is {"label", "kind"} for one piece, or
# {"label": family, "family": true, "members": [[label, kind], ...]} for two or more variants found in this category
# (a family with only one member here, like the Heavenly ones in "Heavenly garden", is a plain row).
static func rows(entries: Array) -> Array:
	var fams := {}
	for e in entries:
		var f := family(str(e[1]))
		if f != "":
			if not fams.has(f):
				fams[f] = []
			fams[f].append(e)
	var out := []
	var done := {}
	for e in entries:
		var f := family(str(e[1]))
		if f != "" and fams[f].size() > 1:
			if done.has(f):
				continue
			done[f] = true
			var members: Array = fams[f].duplicate()
			members.sort_custom(func(a, b):
				var ra := _variant_rank(str(a[1]), str(a[0]))
				var rb := _variant_rank(str(b[1]), str(b[0]))
				return ra < rb if ra != rb else before(str(a[0]), str(b[0])))
			out.append({"label": f, "family": true, "members": members})
		else:
			out.append({"label": str(e[0]), "kind": str(e[1])})
	out.sort_custom(func(a, b): return before(a["label"], b["label"]))
	return out


# ---- the right-hand pickers ----

# A ground block's Kind, in groups (Ted: "borders, edging or world borders"). Every GroundBlock kind is in exactly one;
# a kind added later and not put in one here shows under "More" (tests check there are none).
const GROUND_GROUPS := [
	["Grass, dirt and sand", ["grass", "dirt", "gravel", "sand", "earth", "earth_rocky",
			"earth_weeds", "red_earth", "bark_chips"]],
	["Garden beds and paths", ["landscaping", "flowerbed", "stepping_stones"]],
	["Tile floors", ["marble", "granite"]],
	["Paving and sidewalks", ["paving", "crazy", "cobbles", "pavers", "sidewalk", "concrete", "asphalt"]],
	["Parking", ["parking", "parking_double", "parking_spot", "parking_accessible"]],
	["Curbs", ["edge_curb"]],
	["Fences", ["edge_privacy"]],
	["Edgings (low)", ["edge_brick", "edge_stone", "edge_ceramic", "edge_hedge", "edge_fence", "edge_logs", "edge_rocks",
			"edge_quartz", "edge_hellfire"]],
	["Tall hedges", ["hedge_tall", "hedge_tall_wild", "hedge_tall_autumn", "hedge_tall_snow", "hedge_tall_blossom",
			"hedge_tall_thorn"]],
	["World borders", ["border_wall", "border_palisade", "border_trees", "border_houses", "border_cottages", "border_cliff", "border_clouds",
			"border_pearly", "border_obsidian", "border_bones"]],
	["Foam and clouds", ["foam_falls", "foam_suds", "cloud_white", "cloud_sunset", "cloud_storm"]],
	["Books", ["edge_books"]],   # (Dec 21: book_row.gd)
	["Graveyard", ["grave_mound", "grave_earth"]],
	["Hell", ["hell_cinders", "hell_lava", "hell_brimstone", "hell_bed", "lava_flags", "lava_pool"]],
	["Heaven", ["holy_pool"]],   # (holy_water.gd)
]

# An effect's kind, in groups. Same rule: every MapFx kind in one, anything new under "More".
const EFFECT_GROUPS := [
	["Magic and holy", ["sparkles", "swirl", "drawn_in", "holy_light", "hearts", "shooting_stars", "little_wings", "little_halo"]],
	["Nature", ["fireflies", "dust", "leaves", "petals", "feathers", "bubbles"]],
	["Fire and smoke", ["embers", "fire_small", "fire", "fire_big", "brimstone", "smoke", "steam", "exhaust"]],
	["Spooky", ["souls", "ghosts", "haunting", "demon_eyes"]],
	["Music", ["notes"]],
	["Fireworks", ["fireworks", "fireworks_peony", "fireworks_rings", "fireworks_hearts", "fireworks_stars",
			"fireworks_willows", "fireworks_crackle", "fireworks_palms", "fireworks_halos", "fireworks_finale", "fountain"]],
]


# groups: GROUND_GROUPS-style; names: id -> label. Returns [[group name, [[id, label], ...]], ...] with each group's
# items A to Z, and "More" for ids in `names` that no group lists.
static func picker_groups(groups: Array, names: Dictionary) -> Array:
	var out := []
	var seen := {}
	for g in groups:
		var items := []
		for id in g[1]:
			if names.has(id):
				items.append([id, str(names[id])])
				seen[id] = true
		items.sort_custom(func(a, b): return before(a[1], b[1]))
		if not items.is_empty():
			out.append([g[0], items])
	var more := []
	for id in names:
		if not seen.has(id):
			more.append([id, str(names[id])])
	if not more.is_empty():
		out.append(["More", more])
	return out


# The group an id is in ("" if none).
static func group_of(groups: Array, id: String) -> String:
	for g in groups:
		for it in g[1]:
			if str(it[0]) == id:
				return str(g[0])
	return ""
