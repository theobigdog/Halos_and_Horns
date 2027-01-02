# What a "building" piece's Appearance ("look") and Color rows in Creative say, per kind (Ted, Dec 14: "For the new
# buildings, can we change Appearance and the Colors to more what it actually is or looks like?"). Every walk-in and
# the other kinds that went through the generic "Colors 1..4" get a name for each look here, read off its builder
# (the colour lists indexed by look, or the look's own name where the builder has one); kinds whose script already
# names its looks (trees, signs, playground, rides...) are routed to that list. Creative reads this through
# HollowBuildings.look_names(kind) / color_label(kind) and nothing else, so a new kind only needs a line here.
#   names(kind)        the Appearance list, one name per look (look 0 first); [] = the look changes nothing, so
#                      Creative hides the row. A kind not listed anywhere falls back to "Colors 1..4".
#   color_label(kind)  what the Color row tints ("" = the row is hidden: a colour would do nothing there). The opera house's: choir_colors.gd
# On-screen text is American spelling. The map still stores "look" as a number: renaming here changes no map.
extends RefCounted

const FALLBACK := ["Colors 1", "Colors 2", "Colors 3", "Colors 4"]

# One name per look, look 0 first. Colour words follow the builders' own lists (WALL, SHUT, AWN, ROOF... by look).
const NAMES := {
	# house_cottage.gd WALL / SHUT
	"cottage": ["Cream, green shutters", "Pale blue, red shutters", "Pink, blue shutters", "Sage, yellow shutters"],
	# house_townhouse.gd WALL / DOOR_COL
	"townhouse": ["Brick red, blue door", "Ochre, maroon door", "Slate blue, mustard door", "Teal, plum door"],
	# house_shop.gd WALL / AWN
	"shop": ["Blue-gray, green awning", "Cream, red awning", "Coral, blue awning", "Mint, purple awning"],
	# house_barn.gd WALL / SHAKES
	"barn": ["Barn red", "Weathered gray", "Brown stain", "Blue"],
	# music_store.gd WALL / FRAME
	"music": ["Red brick, green trim", "Navy, red trim", "Purple", "Green, brown trim"],
	# bakery.gd WALL / STRIPE ("rose, mint, butter, powder blue")
	"bakery": ["Rose pink", "Mint green", "Butter yellow", "Powder blue"],
	# classroom.gd MARBLE / GILD / ROOF (the Angel School)
	"classroom": ["White and gold, sky-blue roof", "Cream and gold, golden roof", "Gray and silver, slate roof",
		"Blush and rose gold, lavender roof"],
	# demon_school.gd BRICKS / PAINT ("bile, oxblood, rust, bruise")
	"demon_school": ["Bile-green paint", "Oxblood paint", "Rust paint", "Bruise-purple paint"],
	# demon_store.gd PAINT ("oxblood, bile, bruise, soot") / VELVET / SLATES
	"demon_store": ["Oxblood red trim", "Bile green trim", "Bruise purple trim", "Soot black, orange trim"],
	# tavern.gd LIME / DOOR_COL
	"tavern": ["Whitewash, brown door", "Honey, green door", "Rose, red door", "Pale blue, blue door"],
	# log_lodge.gd WOOD / DOORS
	"log_lodge": ["Honey pine, green door", "Dark spruce, red door", "Weathered gray, blue door", "Hellish: charred logs, ember chinking"],
	# computer_shop.gd NAMES (its header: heavenly, hellish, two plain)
	"computer_shop": ["Heavenly: Cloud Nine Computing", "Hellish: Firewall & Brimstone", "Gray render: Reboot & Respawn",
		"Warm brick: Sandbox Systems"],
	# pawn_shop.gd NAMES (0, 2 hell; 1, 3 heaven)
	"pawn_shop": ["Hellish: Soul Exchange", "Heavenly: Pearly Pawn", "Hellish, ember brick: Pawned Souls",
		"Heavenly, pale blue: Second Chances"],
	# brimstone_forge.gd LOOKS
	"forge": ["Hellish: black basalt", "Hellish: red hellstone", "Heavenly: white stone", "Heavenly: dawn sandstone"],
	# laundromat.gd NAMES
	"laundromat": ["Hellish: Wash & Damnation", "70s coin-op: Spin Cycle of Torment", "Neon night: The Agitator",
		"Heavenly: Next to Godliness"],
	# crooked_crypt.gd LOOKS
	"crooked_crypt": ["Mossy gray", "Black basalt", "Bone ossuary", "Ashen"],
	# cloister.gd LOOKS
	"cloister": ["Pale limestone", "Golden sandstone", "Overgrown", "Snowbound"],
	# lighthouse.gd LOOKS
	"lighthouse": ["White and gold", "Red and white bands", "Weathered gray stone", "Night watch (lit)"],
	"darkhouse": ["Festering basalt", "Bile-green rot", "Charred bone-ash", "Black vigil (lit)"],
	# halo_cafe.gd header (0, 1, 3 heaven; 2 hell)
	"halo_cafe": ["Holy Grounds: white and sky blue", "Golden Hour: cream and honey", "Hellish: Devil's Brew",
		"Cloud Nine: sky-blue walls"],
	# butcher_shop.gd pal()
	"butcher_shop": ["Prime Evil: soot brick, blood red", "The Devil's Cut: oxblood and bone", "Cleaver & Brimstone: charcoal and ember",
		"Meat Your Maker: flesh pink"],
	# hollow_buildings.gd CHAPEL_WALL / CHAPEL_ROOF
	"chapel": ["Gray stone, slate roof", "Sandstone, red roof", "Green-gray stone, green roof", "Lilac-gray stone, purple roof"],
	# demon_den.gd ROOFS (its walls are near-black in every look)
	"den": ["Blood-red roof", "Ash-gray roof", "Bruise-purple roof", "Rust-brown roof"],
	# ruin_house.gd WALLS
	"ruin": ["Gray stone", "Sandstone", "Green-gray stone", "Rose-gray stone"],
	# hollow_buildings.gd GATE_IRON / GATE_STONE / GATE_TIP
	"gate": ["Black iron, gray stone", "Green iron, sandstone", "Rusty iron, sage stone", "Black iron, gilded tips"],
	"gate_open": ["Black iron, gray stone", "Green iron, sandstone", "Rusty iron, sage stone", "Black iron, gilded tips"],
	"arch_gate": ["Black iron, gray stone", "Green iron, sandstone", "Rusty iron, sage stone", "Black iron, gilded tips"],
	"arch_gate_open": ["Black iron, gray stone", "Green iron, sandstone", "Rusty iron, sage stone", "Black iron, gilded tips"],
	# hollow_buildings.gd DUMPSTER_PAINT
	"dumpster_open": ["Green", "Blue", "Rust red", "Gray"],
	# sand_pile.gd LOOKS
	"sand_pile": ["Play sand", "Beach sand", "Red desert sand", "Builder's sand"],
}
# Powerables (power_triggers.gd): every modern kind shares M_HOUSING / M_ACCENT, every medieval one O_METAL / O_WOOD.
const POWER_MODERN := ["Safety yellow, red", "Steel gray, black", "Fire red, black", "White, red"]
const POWER_MEDIEVAL := ["Black iron, oak", "Bronze, dark oak", "Dark iron, pale wood", "Gilded, ebony"]
const POWER_BELL := ["Brass", "Steel", "Red enamel", "Black"]

# What the Color row tints, for the kinds that take a "color" (editor.gd's _make_node: Models.tint, Playground.paint,
# Rides.recolor, Disco.recolor). Every other building kind has no Color row.
const COLOR_LABELS := {
	"sticker": "Color",   # (its paper: Dec 27)
	"curb": "Concrete color", "curb_corner": "Concrete color", "curb_post": "Concrete color", "curb_inner": "Concrete color",
	# playground.gd PARTS: what takes the colour in each
	"picnic_table": "Wood stain",
	"slide": "Slide color",          # (the chute and the side panels)
	"swingset": "Frame color",
	"jungle_gym": "Frame color",
	"monkey_bars": "Frame color",
	"rope_swing": "Seat stain",      # (the plank)
	# the fountains' stone (fountain.gd / fountains.gd mark it), stained by the colour
	"fountain": "Stone color",
	"fountain_small_neutral": "Stone color", "fountain_small_holy": "Stone color", "fountain_small_evil": "Stone color",
	"fountain_medium_neutral": "Stone color", "fountain_medium_holy": "Stone color", "fountain_medium_evil": "Stone color",
	"fountain_large_neutral": "Stone color", "fountain_large_holy": "Stone color", "fountain_large_evil": "Stone color",
	# rides: merry_go_round.gd "repaints the main wedges", carousel.gd "the roof's coloured stripes and the valance",
	# conveyor_belt.gd "the side panels", big_wheel.gd "the cabins"
	"merry_go_round": "Deck color",
	"carousel": "Roof stripe color",
	"conveyor_belt": "Side panel color",
	"big_wheel": "Cabin color",
	# disco.gd recolor: the spots it throws and the mirror tiles
	"disco_ball": "Light color",
	"disco_ball_stand": "Light color",
}

static var _hb: GDScript = null


static func _HB() -> GDScript:
	if _hb == null:
		_hb = load("res://scripts/hollow_buildings.gd")
	return _hb


# The Appearance list for a building kind ([] = no Appearance row).
static func names(kind: String) -> Array:
	if NAMES.has(kind):
		return NAMES[kind]
	var HB := _HB()
	if HB.HolyLights.StreetLamps.has(kind):   # (Dec 22)
		return HB.HolyLights.StreetLamps.LOOKS
	if kind in HB.PLANTS and HB.Plants.FloraGarden.FlowerColors.has(kind):   # (its flowers' colors: Dec 27)
		return HB.Plants.FloraGarden.FlowerColors.names(kind)
	if kind in HB.PLANTS or kind in HB.SmallThings.KINDS or kind in HB.HOOKS or kind in HB.HOLY_LIGHTS:
		return []   # (built the same whatever the look)
	if kind in HB.PowerTriggers.KINDS:
		return POWER_BELL if kind == "power_button_bell" else POWER_MEDIEVAL if kind.ends_with("_medieval") else POWER_MODERN
	if kind in HB.Trees.EVERGREEN:
		return []   # (the seasons pass them by)
	if kind in HB.TREES:   # (seasons, or which fire an evil tree burns with)
		return HB.Trees.EvilFlora.LOOKS if HB.Trees.EvilFlora.TREES.has(kind) else HB.Trees.LOOKS
	if kind in HB.WATERFALLS:   # (clear, glacier, heavenly, lava)
		return HB.Waterfall.LOOKS
	if kind in HB.CURBS:   # (a curb's condition: the same wear looks as the street pieces)
		return load("res://scripts/models.gd").LOOK_NAMES
	if kind in HB.SIGNS:   # (wear, or a speed limit's speed)
		return HB.RoadSigns.looks(kind)
	if kind in HB.PLAYGROUND:   # (wear looks; the rope swing's branch height)
		return HB.Playground.looks(kind)
	if kind in HB.RIDES:
		return HB.Rides.looks(kind)
	if kind in HB.PARTY:   # (a disco ball's drop or stand; the dance floor's colours)
		return HB.DanceFloor.LOOKS if kind == "dance_floor" else HB.Disco.looks(kind)
	if kind in HB.LOGS:   # (the wood)
		return HB.LogCabin.looks(kind)
	if kind in HB.WaysideShrine.KINDS:
		return HB.WaysideShrine.looks(kind)
	if kind in HB.CLOUD_HOUSES:
		return HB.CloudHouses.looks(kind)
	if kind in HB.HolyHouses.KINDS:   # (Dec 17: heavenly / hellish houses)
		return HB.HolyHouses.looks(kind)
	if kind in HB.PearlyCheckpoint.KINDS:
		return HB.PearlyCheckpoint.looks(kind)
	if kind in HB.HellGate.KINDS:
		return HB.HellGate.looks(kind)
	if kind in HB.GallowsStocks.KINDS:
		return HB.GallowsStocks.looks(kind)
	if HB.Outhouse.has(kind):
		return HB.Outhouse.looks(kind)
	if HB.Hoops.has(kind):   # (Dec 21: basketball hoops)
		return HB.Hoops.looks(kind)
	if HB.VolleyNet.has(kind):   # (Dec 22)
		return HB.VolleyNet.looks(kind)
	if HB.NetCourts.has(kind):   # (Dec 25)
		return HB.NetCourts.looks(kind)
	if HB.NetGear.has(kind):
		return HB.NetGear.looks(kind)
	if HB.HotTub.has(kind):
		return HB.HotTub.looks(kind)
	if HB.Firepit.has(kind):
		return HB.Firepit.looks(kind)
	if kind in HB.BoneBridge.KINDS:
		return HB.BoneBridge.looks(kind)
	if HB.SwampPieces.has(kind):   # (Dec 22: the lava swamp)
		return HB.SwampPieces.looks(kind)
	if kind in HB.TreeOfLife.KINDS:
		return HB.TreeOfLife.looks(kind)
	if kind in HB.AshStone.KINDS:   # (Dec 22: the ash daylight pieces)
		return HB.AshStone.looks(kind)
	if HB.AcrePieces.has(kind):   # (Dec 23)
		return HB.AcrePieces.looks(kind)
	if HB.DayPieces.has(kind):   # (Dec 23)
		return HB.DayPieces.looks(kind)
	if HB.WinterPieces.has(kind):   # (Dec 23)
		return HB.WinterPieces.looks(kind)
	if HB.NeonSigns.has(kind):
		return HB.NeonSigns.looks(kind)
	if HB.WetStreet.has(kind):
		return HB.WetStreet.looks(kind)
	if HB.UndercroftPieces.has(kind):   # (Dec 23)
		return HB.UndercroftPieces.looks(kind)
	if HB.AcreHeights.has(kind):   # (Jan 1 2027)
		return HB.AcreHeights.looks(kind)
	if HB.WellDonePieces.has(kind):   # (Dec 25)
		return HB.WellDonePieces.looks(kind)
	if HB.MuseumPieces.has(kind):   # (Dec 25)
		return HB.MuseumPieces.looks(kind)
	if HB.FunfairPieces.has(kind):   # (Dec 26)
		return HB.FunfairPieces.looks(kind)
	if HB.OfficePieces.has(kind):   # (Dec 26)
		return HB.OfficePieces.looks(kind)
	if HB.HaloWorksPieces.has(kind):   # (Dec 26)
		return HB.HaloWorksPieces.looks(kind)
	if HB.ChoirPieces.has(kind):   # (Dec 26)
		return HB.ChoirPieces.looks(kind)
	if HB.LostPieces.has(kind):   # (Dec 26)
		return HB.LostPieces.looks(kind)
	if HB.SkyPieces.has(kind):   # (Jan 1)
		return HB.SkyPieces.looks(kind)
	if HB.Blankets.has(kind):   # (Dec 27)
		return HB.Blankets.looks(kind)
	if HB.Stickers.has(kind):
		return HB.Stickers.looks(kind)
	return FALLBACK


# What the Color row is called for a building kind ("" = no Color row).
static func color_label(kind: String, look := 0) -> String:
	var choir: String = load("res://scripts/choir_colors.gd").label(kind, look)   # (the opera house: Dec 28)
	return choir if choir != "" else str(COLOR_LABELS.get(kind, ""))
