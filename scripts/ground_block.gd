# Rectangular ground blocks for map floors: grass, dirt, gravel, landscaping (mulch bed), flowerbed, sand.
# (Ted's wife, Nov 25: "Can I have rectangular grass structure blocks floor options".)
#
# make(kind, size) builds a box of `size` (x width, y thickness, z depth) standing on y = 0 with a
# slightly rounded top edge, plus a StaticBody3D with a BoxShape3D covering exactly the box.
# How it looks: one shared shader (one ShaderMaterial per kind, made once) paints the top in world-space
# metres, so blocks of any size never stretch and neighbouring blocks line up; the sides show soil layers
# (topsoil, subsoil, clay, stones) measured down from the top, with the top material lipping over the
# edge. Small extras are MultiMeshes placed with a seed from the kind and size (identical blocks look
# identical, nothing random at run time): grass tufts, soil clods, a few bigger stones, an edging of
# stones or timber boards, shrubs and flowers. Low graphics: a cheaper shader and no small extras
# (edgings, shrubs and flowers stay, since they are what the bed is).
extends RefCounted

const Surfaces = preload("res://scripts/surfaces.gd")
const Flora = preload("res://scripts/flora.gd")
const NatureLook = preload("res://scripts/nature_look.gd")

const KINDS := {
	"grass": "Grass",
	"dirt": "Dirt",
	"gravel": "Gravel",
	"landscaping": "Landscaping (mulch bed)",
	"flowerbed": "Flowerbed",
	"sand": "Sand",
	"parking": "Parking lot",
	# Ted's wife, Nov 27: single spots (an accessible one too), and plain road surfaces with no markings
	"parking_spot": "Parking spot",
	"parking_accessible": "Accessible parking spot",
	"asphalt": "Plain asphalt",
	"concrete": "Plain concrete",
	# Ted, Nov 28: paving that covers any area without stretching (Sara had stretched and repeated a dungeon floor
	# tile under a whole town), a real concrete sidewalk with a joint between every slab, and edgings to line
	# things with. NEW KINDS GO AT THE END: a map stores a block's kind as its place in this list ("look").
	"paving": "Paving: flagstones",
	"crazy": "Paving: crazy paving",
	"cobbles": "Paving: cobblestones",
	"pavers": "Paving: brick pavers",
	"sidewalk": "Sidewalk (concrete slabs)",
	"edge_rocks": "Edging: rocks",
	"edge_fence": "Edging: little picket fence",
	"edge_logs": "Edging: log roll",
	"edge_ceramic": "Edging: glazed ceramic scallops",
	"edge_brick": "Edging: bricks on the slant",
	"edge_stone": "Edging: cut stone curb",
	"edge_hedge": "Edging: low box hedge",
	"parking_double": "Parking lot (two rows)",   # (Sara, Nov 28, with a picture: stalls nose to nose along a centre line)
	# (Sara, Nov 28: "a rectangular mound of disturbed dirt that could be used in a graveyard to indicate that
	# someone was recently buried in that plot")
	"grave_mound": "Fresh grave (mound of dirt)",
	# (Ted, Dec 2: "can you also make the hell-equivalent of flower-beds? - maybe a few other options like this")
	"hell_cinders": "Hell: cinders and ash",
	"hell_lava": "Hell: lava cracks",
	"hell_brimstone": "Hell: brimstone",
	"hell_bed": "Hell garden bed",
	# (Ted, Dec 3: "Floor dirt large (Ground)" and the other dirt and path floors as ground you can paint: one
	# kind to match each of those models; Creative's "Turn into paintable ground" swaps the models for these)
	"earth": "Earth floor (packed, mossy)",
	"earth_rocky": "Earth floor, rocky",
	"earth_weeds": "Earth floor, weedy",
	"grave_earth": "Graveyard earth",
	"stepping_stones": "Path: mossy stepping stones",
	"red_earth": "Red earth",
	"grass_messy": "Grass, messy (unkempt)", "grass_meadow": "Grass, wild meadow",
	# (Ted, Dec 14: tall hedges that stretch like the low one, for mazes and the world border, and border pieces that
	# read as "the world ends here": world_border.gd)
	"hedge_tall": "Tall hedge, trimmed", "hedge_tall_wild": "Tall hedge, overgrown", "hedge_tall_autumn": "Tall hedge, autumn",
	"hedge_tall_snow": "Tall hedge, snowy", "border_wall": "Border: tall stone wall", "border_palisade": "Border: stockade (log palisade)",
	"border_trees": "Border: dense tree line", "border_houses": "Border: row of house backs", "border_cliff": "Border: cliff face",
	# (Ted, Dec 15: "a few more border options - 2-3 for heavenly borders and 2-3 for hellish borders":
	# world_border_heaven.gd and world_border_hell.gd)
	"hedge_tall_blossom": "Tall hedge, heavenly blossom", "border_clouds": "Border: cloud bank",
	"border_pearly": "Border: pearl and gold railing",
	"hedge_tall_thorn": "Tall hedge, hellish briar", "border_obsidian": "Border: obsidian and lava crags",
	"border_bones": "Border: iron spikes and bones",
	# (Ted, Dec 16: "heavenly" and "hellish" edgings: "a line of fire, or brimstone or something, and then beautiful quartz
	# or some shit for the angels": edgings_holy.gd)
	"edge_quartz": "Edging: heavenly quartz crystals", "edge_hellfire": "Edging: hellfire on brimstone",
	# (Dec 21: foam and clouds you walk through, foam_bank.gd and cloud_bank.gd)
	"foam_falls": "Foam: waterfall", "foam_suds": "Foam: soapsuds",
	"cloud_white": "Cloud (walk-through)", "cloud_sunset": "Cloud (walk-through), sunset", "cloud_storm": "Cloud (walk-through), storm",
	# (Ted, Dec 21: the row of house backs "with more medievally structures instead": border_cottages.gd)
	"border_cottages": "Border: row of cottage backs",
	"edge_books": "Row of books (stretchable)",   # (Dec 21: book_row.gd; for shelves and tables)
	# (a map builder, Dec 21: "Please add marble and granite tile as flooring options"; its stone is the key "style")
	"marble": "Floor: marble tile", "granite": "Floor: granite tile",
	"lava_flags": "Hell: pale flagstones, lava in the cracks",   # (Dec 22: the ash daylight map's path)
	"lava_pool": "Hell: molten lava, flame-orange",   # (...and what spills beside it)
	"bark_chips": "Playground bark chips",   # (a map builder, Dec 22: big pale chips, not the mulch's shreds: bark_chips.gd)
	"edge_curb": "Curb, stretchable (straight, mitered or curved)",   # (Dec 22: curb_run.gd)
	"edge_privacy": "Privacy fence (stretchable)",   # (Dec 22: privacy_fence.gd; its style and wood are the key "style")
	"holy_pool": "Heaven: holy water",   # (it slows demons as lava slows angels: holy_water.gd, slow_ground.gd)
}
# The dirt and path models each of those stands in for ("Turn into paintable ground"). Left out: the corner piece
# (half stone tiles) and the grave with its hole.
const FROM_MODEL := {"dungeon/floor_dirt_large": "earth", "dungeon/floor_dirt_small_A": "earth",
		"dungeon/floor_dirt_small_B": "earth", "dungeon/floor_dirt_small_C": "earth", "dungeon/floor_dirt_small_D": "earth",
		"dungeon/floor_dirt_large_rocky": "earth_rocky", "dungeon/floor_dirt_small_weeds": "earth_weeds",
		"halloween/floor_dirt": "grave_earth", "halloween/floor_dirt_small": "grave_earth",
		"halloween/path_A": "stepping_stones", "halloween/path_B": "stepping_stones", "halloween/path_C": "stepping_stones",
		"halloween/path_D": "stepping_stones", "medieval/building_dirt": "red_earth"}
const NATURAL := ["earth", "earth_rocky", "earth_weeds", "grave_earth", "stepping_stones", "red_earth", "bark_chips"]
const HELL := ["hell_cinders", "hell_lava", "hell_brimstone", "hell_bed", "lava_flags", "lava_pool"]
const HEAVEN := ["holy_pool"]
const STREET_KINDS := ["parking", "parking_spot", "parking_accessible", "asphalt", "concrete", "paving", "crazy",
		"cobbles", "pavers", "sidewalk", "parking_double"]   # (Street/Road too)
const PAVINGS := ["paving", "crazy", "cobbles", "pavers"]
# Kinds with an Appearance (Sara, Dec 7: "Floor tiles have the ability to change their 'Look' (weathered,
# bloodstained, new, charred, etc). Please add this ability to 'paving: crazy paving' and any structures like it"):
# every paved, slabbed or tarmacked surface and the stepping stones. A piece's "wear" is its place in
# Models.LOOK_NAMES; 0 (Weathered) is how they were always drawn, so maps without it look as they did.
const WEARS := ["parking", "parking_spot", "parking_accessible", "asphalt", "concrete", "paving", "crazy", "cobbles",
		"pavers", "sidewalk", "parking_double", "stepping_stones", "marble", "granite", "edge_curb"]
const WEAR_COUNT := 8


static func takes_wear(kind: String) -> bool:
	return kind in WEARS


# Kinds with a "rough neighborhood" look (Ted, Dec 21): a piece's `rough` key, true or left out; without it a row is as it
# always was, and it picks the very same houses either way (border_rough.gd, border_cottages.gd).
const ROUGHS := ["border_houses", "border_cottages"]


static func takes_rough(kind: String) -> bool:
	return kind in ROUGHS


# Polished stone floors (Dec 21) and the stones they come in: a piece's "style" is its place here (left out: the first).
# The tiles are about TILE across, whole ones to every edge of the block however it is stretched (as the sidewalk's slabs).
const TILES := {"marble": ["White", "Cream", "Black", "Green", "Rose", "Black and white checks"],
		"granite": ["Grey", "Black", "Pink", "Brown and gold", "Grey and black checks"]}


static func styles(kind: String) -> Array:
	if kind == "flowerbed":   # (its flowers' colors: Dec 27)
		return FlowerColors.names(kind)
	return PrivacyFence.styles() if kind == PrivacyFence.KIND else TILES.get(kind, [])


# Grass is one kind with a slider now (key "grow": grass_growth.gd). The two older kinds stay in KINDS so that old maps load
# and look as they did, but Creative no longer offers them; a piece with "grow" is drawn by the slider whichever it was.
const FlowerColors = preload("res://scripts/flower_colors.gd")
const GrassGrowth = preload("res://scripts/grass_growth.gd")
const Outline = preload("res://scripts/ground_outline.gd")   # (round corners, a side cropped off: Dec 22)
const GRASSES := ["grass", "grass_messy", "grass_meadow"]
const OLD_GRASS := ["grass_messy", "grass_meadow"]


# Where a grass piece stands on the slider (an old one: the place that looks most like it); -1 for anything else.
static func grow_of(p: Dictionary) -> int:
	var kind := kind_of(p)
	if not kind in GRASSES:
		return -1
	return clampi(int(p.get("grow", {"grass": GrassGrowth.LAWN, "grass_messy": GrassGrowth.MESSY, "grass_meadow": GrassGrowth.MEADOW}[kind])), 0, GrassGrowth.KEMPT)


# What a piece's kind has more than one of: a tile's stone, or how far its grass has grown (-1: drawn as ever).
static func _variant_of(p: Dictionary, kind: String) -> int:
	if kind == "flowerbed":
		return clampi(int(p["style"]), 0, styles(kind).size() - 1) if int(p.get("style", 0)) > 0 else -1
	if TILES.has(kind) or kind == PrivacyFence.KIND:
		return clampi(int(p.get("style", 0)), 0, styles(kind).size() - 1)
	return clampi(int(p["grow"]), 0, GrassGrowth.KEMPT) if kind in GRASSES and p.has("grow") else -1   # (p may lack "type" here)


# Edgings: a thin line of rocks, pickets, tiles... along the block's longer side. "size" is still x, y, z: the
# longer of x and z is the run, the shorter how thick it is, y how tall. No slab under them. Their colour is
# REPLACED by the block's colour when it has one (white: as they come), so a rock edging can be white marble
# and the ceramic one any glaze.
const EDGINGS := ["edge_rocks", "edge_fence", "edge_logs", "edge_ceramic", "edge_brick", "edge_stone", "edge_hedge",
		"hedge_tall", "hedge_tall_wild", "hedge_tall_autumn", "hedge_tall_snow", "border_wall", "border_palisade", "border_trees",
		"border_houses", "border_cliff", "hedge_tall_blossom", "border_clouds", "border_pearly", "hedge_tall_thorn", "border_obsidian", "border_bones",
		"edge_quartz", "edge_hellfire",   # (the tall ones are BORDERS too: world_border*.gd; these two edgings_holy.gd)
		"foam_falls", "foam_suds", "cloud_white", "cloud_sunset", "cloud_storm",   # (SOFT)
		"border_cottages", "edge_books", "edge_curb", "edge_privacy"]
const EDGE_COLORS := {"edge_rocks": Color(0.56, 0.54, 0.5), "edge_fence": Color(0.66, 0.5, 0.33), "edge_logs": Color(0.74, 0.58, 0.39),
		"edge_ceramic": Color(0.74, 0.33, 0.2), "edge_brick": Color(0.62, 0.3, 0.22), "edge_stone": Color(0.6, 0.6, 0.58),
		"edge_hedge": Color(0.2, 0.42, 0.16),
		"hedge_tall": Color(0.2, 0.38, 0.15), "hedge_tall_wild": Color(0.22, 0.4, 0.15), "hedge_tall_autumn": Color(0.5, 0.3, 0.13),
		"hedge_tall_snow": Color(0.18, 0.33, 0.15), "border_wall": Color(0.62, 0.6, 0.55), "border_palisade": Color(0.5, 0.4, 0.3),
		"border_trees": Color(0.24, 0.4, 0.16), "border_houses": Color(0.86, 0.8, 0.66), "border_cottages": Color(0.9, 0.87, 0.79), "border_cliff": Color(0.56, 0.53, 0.48),
		"hedge_tall_blossom": Color(0.3, 0.46, 0.22), "border_clouds": Color(0.96, 0.95, 0.92), "border_pearly": Color(0.93, 0.91, 0.86),
		"hedge_tall_thorn": Color(0.2, 0.08, 0.07), "border_obsidian": Color(0.1, 0.09, 0.1), "border_bones": Color(0.16, 0.14, 0.13),
		"edge_quartz": Color(0.97, 0.68, 0.76), "edge_hellfire": Color(1.0, 0.36, 0.06),
		"foam_falls": Color.WHITE, "foam_suds": Color.WHITE, "cloud_white": Color.WHITE, "cloud_sunset": Color.WHITE, "cloud_storm": Color.WHITE,
		"edge_books": Color(0.5, 0.27, 0.17), "edge_curb": CurbRun.TOP, "edge_privacy": Color(0.8, 0.5, 0.25)}   # (a colour tints the crystals; the fire and its glow)
const _KIND_ID := {"grass": 0, "dirt": 1, "gravel": 2, "landscaping": 3, "flowerbed": 4, "sand": 5, "parking": 6,
		"parking_spot": 7, "parking_accessible": 8, "asphalt": 9, "concrete": 10, "paving": 11, "crazy": 12, "cobbles": 13,
		"pavers": 14, "sidewalk": 15, "parking_double": 16, "grave_mound": 17,
		"hell_cinders": 18, "hell_lava": 19, "hell_brimstone": 20, "hell_bed": 21,
		"earth": 22, "earth_rocky": 23, "earth_weeds": 24, "grave_earth": 25, "stepping_stones": 26, "red_earth": 27,
		"grass_messy": 0, "grass_meadow": 0, "marble": 28, "granite": 29, "lava_flags": 30, "lava_pool": 31, "bark_chips": 32, "holy_pool": 33}
const END_MARGIN := 0.5   # a lot's plain asphalt past the first and last stalls (Ted's wife, Nov 27)
# Default sizes for new pieces of these kinds
const RunBend = preload("res://scripts/run_bend.gd")   # (edgings and borders that turn a corner: Dec 21)
const CurbRun = preload("res://scripts/curb_run.gd")   # (the curb, any length and round corners: Dec 22)
const PrivacyFence = preload("res://scripts/privacy_fence.gd")   # (the privacy fence: Dec 22)
const BorderSolids = preload("res://scripts/border_solids.gd")   # (the rows of houses are solid as drawn: Dec 22)
const DEFAULT_SIZES := {"parking": Vector3(STALL_W * 5 + END_MARGIN * 2, 0.1, 5.2), "parking_spot": Vector3(STALL_W, 0.1, 5.2),
		"parking_accessible": Vector3(7.2, 0.1, 5.2),   # (two spots and the aisle between: Dec 20)
		"asphalt": Vector3(6, 0.1, 6), "concrete": Vector3(4, 0.12, 4),
		"marble": Vector3(4, 0.1, 4), "granite": Vector3(4, 0.1, 4), "paving": Vector3(3, 0.1, 3), "crazy": Vector3(3, 0.1, 3), "cobbles": Vector3(3, 0.1, 3), "pavers": Vector3(3, 0.1, 3),
		"sidewalk": Vector3(1.5, 0.15, 1.5),   # one slab: pull a tab to run it on, swing sideways to turn a corner
		"edge_rocks": Vector3(2, 0.14, 0.2), "edge_fence": Vector3(2, 0.3, 0.1), "edge_logs": Vector3(2, 0.22, 0.1),
		"edge_ceramic": Vector3(2, 0.2, 0.1), "edge_brick": Vector3(2, 0.12, 0.12), "edge_stone": Vector3(2, 0.14, 0.15),
		"edge_hedge": Vector3(2, 0.38, 0.32), "parking_double": Vector3(10.4, 0.1, STALL_W * 5 + END_MARGIN * 2),
		"grave_mound": Vector3(1.0, 0.3, 2.1), "hell_bed": Vector3(3, 0.3, 2),
		# (world_border.gd; first guesses)
		"hedge_tall": Vector3(6, 2.4, 0.9), "hedge_tall_wild": Vector3(6, 2.4, 1.0), "hedge_tall_autumn": Vector3(6, 2.4, 0.9),
		"hedge_tall_snow": Vector3(6, 2.4, 0.9), "border_wall": Vector3(6, 3.4, 0.7), "border_palisade": Vector3(6, 3.6, 0.45),
		"border_trees": Vector3(12, 9, 5), "border_houses": Vector3(12, 7.5, 6), "border_cottages": Vector3(12, 7.5, 6), "border_cliff": Vector3(12, 9, 4),
		"hedge_tall_blossom": Vector3(6, 2.4, 0.9), "border_clouds": Vector3(12, 8, 5), "border_pearly": Vector3(6, 3.4, 0.6),
		"hedge_tall_thorn": Vector3(6, 2.6, 1.0), "border_obsidian": Vector3(12, 8, 4), "border_bones": Vector3(6, 3.4, 0.8),
		"edge_quartz": Vector3(2, 0.3, 0.22), "edge_hellfire": Vector3(2, 0.2, 0.3),
		"foam_falls": Vector3(3, 0.2, 1.4), "foam_suds": Vector3(2, 0.3, 1.2),
		"cloud_white": Vector3(6, 2.4, 3), "cloud_sunset": Vector3(6, 2.4, 3), "cloud_storm": Vector3(6, 2.4, 3),
		"edge_books": Vector3(0.6, 0.28, 0.2), "lava_flags": Vector3(4, 0.1, 4), "lava_pool": Vector3(3, 0.08, 3), "holy_pool": Vector3(3, 0.08, 3),
		"edge_curb": Vector3(2, 0.45, 0.45), "edge_privacy": PrivacyFence.DEFAULT}   # (edgings_holy.gd; first guesses)
# The world-border kinds (Ted, Dec 14): tall, stretchable edgings built by world_border.gd, and Creative's "World border"
# palette section (with the other sections each is listed in).
const HEDGE_STEP := 0.2   # m: a hedge taller than this isn't stepped up onto like a curb: you jump it (solid as a tree: Ted, Dec 23)
const BORDERS := ["hedge_tall", "hedge_tall_wild", "hedge_tall_autumn", "hedge_tall_snow", "border_wall", "border_palisade",
		"border_trees", "border_houses", "border_cliff", "hedge_tall_blossom", "border_clouds", "border_pearly", "hedge_tall_thorn", "border_obsidian", "border_bones",
		"border_cottages"]
const HEAVEN_BORDERS := ["hedge_tall_blossom", "border_clouds", "border_pearly"]   # (world_border_heaven.gd)
const HELL_BORDERS := ["hedge_tall_thorn", "border_obsidian", "border_bones"]      # (world_border_hell.gd)
# Nothing to bump into, and nothing rests on them: foam and clouds (Dec 21). Their box is on no layer in a game and only
# for clicking in Creative (metas "pick_only", as a bush's, and "soft": what is placed or dropped there goes through).
const SOFT := ["foam_falls", "foam_suds", "cloud_white", "cloud_sunset", "cloud_storm"]
const FoamBank = preload("res://scripts/foam_bank.gd")
const CloudBank = preload("res://scripts/cloud_bank.gd")
const BookRow = preload("res://scripts/book_row.gd")
const BOOKS := "edge_books"   # (a row of books on a shelf, Dec 21: book_row.gd; stays put where it stands, see there)
const HOLY_EDGINGS := ["edge_quartz", "edge_hellfire"]   # (Dec 16: heavenly quartz and hellfire edgings, edgings_holy.gd)
# Creative palette sections for those (every other edging: Ground, Plants/landscaping, Fences/pillars/walls)
const EDGE_CATS := {"edge_quartz": ["Ground", "Plants/landscaping", "Fences/pillars/walls", "Heavenly garden"],
		"edge_hellfire": ["Ground", "Plants/landscaping", "Fences/pillars/walls", "Hell garden"],
		"foam_falls": ["Ground", "Plants/landscaping"], "foam_suds": ["Ground", "Kitchen"],
		"cloud_white": ["Ground", "World border", "Heavenly garden"], "cloud_sunset": ["Ground", "World border", "Heavenly garden"],
		"cloud_storm": ["Ground", "World border", "Hell garden"], "edge_books": ["Furniture", "Decorations"],
		"edge_curb": ["Street/Road", "Ground"], "edge_privacy": ["Fences/pillars/walls", "World border"]}
const BORDER_CATS := {"hedge_tall": ["World border", "Plants/landscaping", "Fences/pillars/walls"],
		"hedge_tall_wild": ["World border", "Plants/landscaping", "Fences/pillars/walls"],
		"hedge_tall_autumn": ["World border", "Plants/landscaping", "Fences/pillars/walls"],
		"hedge_tall_snow": ["World border", "Plants/landscaping", "Fences/pillars/walls"],
		"border_wall": ["World border", "Fences/pillars/walls", "Castle"], "border_palisade": ["World border", "Fences/pillars/walls", "Castle"],
		"border_trees": ["World border", "Plants/landscaping"], "border_houses": ["World border", "Buildings"],
		"border_cottages": ["World border", "Buildings", "Castle"],
		"border_cliff": ["World border", "Plants/landscaping"],
		"hedge_tall_blossom": ["World border", "Plants/landscaping", "Fences/pillars/walls", "Heavenly garden"],
		"border_clouds": ["World border", "Heavenly garden"],
		"border_pearly": ["World border", "Fences/pillars/walls", "Heavenly garden"],
		"hedge_tall_thorn": ["World border", "Plants/landscaping", "Fences/pillars/walls", "Hell garden"],
		"border_obsidian": ["World border", "Hell garden"],
		"border_bones": ["World border", "Fences/pillars/walls", "Hell garden"]}


# What Creative calls it: "Grass block", but "Sidewalk (concrete slabs)" and "Edging: rocks" as they are.
static func label(kind: String) -> String:
	var name: String = KINDS.get(kind, "Grass")
	if kind == GrassGrowth.PRESET:
		return "Lawn, kempt (golf course)"
	if kind == "grass":
		return "Grass (moss to wildflowers)"
	return name if TILES.has(kind) or kind in PAVINGS or kind in EDGINGS or kind in NATURAL or kind in ["sidewalk", "grave_mound"] else name + " block"
# Parking lots (Ted's wife, Nov 26: "a parking lot or parking spaces that are tilable"): asphalt with painted
# stalls 2.6 m wide and 5 m deep, measured from the block's own back-left corner, so blocks set side by side
# (or back to back) carry on the same pattern. A block 10.5 m deep or more gets a row of stalls along each side
# with the aisle between. Each stall has a concrete wheel stop.
const STALL_W := 2.6
const STALL_D := 5.0

const SHADER := """
shader_type spatial;
render_mode cull_back;
#ifndef PART
// (No part asked for: every ground there is. Each kind gets a text with its own part only: `part`, below this shader.)
#define SOFT
#define BED
#define LOT
#define SLAB
#define PAVED
#define TILED
#define LAVA
#define HOLY
#define WORN
#endif

uniform int kind = 0;
// (No per-instance values here. The block's size and colour used to be set per instance, and a block could
// read another instance's numbers: plain asphalt and concrete came up solid red in Creative. Sara, Nov 28. The
// size is baked into the mesh now (UV2), and a coloured block gets its own copy of the material.)
uniform vec3 tint = vec3(1.0);   // Creative's colour for the block (white: as it comes)
uniform float grow = 0.0;        // grass: -1 moss, 0 the lawn, 1 the ground under a tall meadow, 1.2 a kempt lawn (grass_growth.gd)
uniform int stone_look = 0;      // marble and granite tiles: which stone (TILES)
uniform int wear = 0;            // its Appearance: 0 weathered (as always), 1 clean... (wear_top; a material each)
varying vec2 bs;                 // the block's size across: x and z (parking: where the stalls go)
global uniform float snow_cover;
// Where ground meets ground (Ted, Dec 6: "brimstone into ash, each into the grass Land; gravel, dirt likewise", not
// a hard line): ground_mix.gd's map of every ground block seen from above (per texel: kind + 1, how far its top
// stands over the land, its colour's place in the palette along the last row, 1 if it blends), and the land.
global uniform sampler2D ground_mix;
global uniform vec4 ground_mix_rect;   // the map's corner x, z, metres per texel, and 1 when there is one
global uniform int land_biome;         // terrain.gd's biome for the land (-1: a flat floor, nothing to blend into)
global uniform float land_water;
// A shaped block's ragged edge (Ted, Dec 2): 0.5 on the ragged line, more inside it, less outside (where
// there are only crumbs, then nothing). edge_w = 0: a plain block, no ragged edge.
uniform sampler2D edge_map : filter_linear, repeat_disable;
uniform float edge_w = 0.0;
uniform float jag = 1.0;         // 0: a smoothed edge without the ragged one (Ted, Dec 4): a clean line, no crumbs
uniform vec2 edge_lo = vec2(0.0);
uniform vec2 edge_size = vec2(1.0);

// AI-made surface (Ted, Dec 3: SDXL on his 4090; see AI below the shader): a seamless photo-like colour and
// height for the street kinds, laid in metres like the procedural pattern it replaces. ai_tile = 0: none (Low
// graphics, the other kinds, or AI_TEXTURES off), and the procedural surface is drawn as before.
uniform sampler2D ai_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ai_h : filter_linear_mipmap, repeat_enable;
uniform float ai_tile = 0.0;    // metres one copy of the picture covers
uniform float ai_depth = 0.01;  // metres from the picture's lowest to its highest point (the bump and AO)

varying vec3 wp;      // world position (metres)
varying vec3 lp;      // the same, turned the block's way (not shifted): paving runs square to its block, and
                      // blocks turned the same way carry one pattern across the join
varying vec3 op;      // object position (metres: the mesh is built at full size)
varying vec3 on;      // object normal
varying float across; // coordinate across the block's long axis (furrows run along it)
varying float dep;    // depth below the top surface (metres)
varying vec2 arcl;    // a side that follows a round corner (ground_outline.gd): how far along the outline it is, and 1
varying float own_off; // how far the block's top stands over the land (a bent block carries it in COLOR.a)
// Bent over the hills (drape.gd, Ted, Dec 2): the vertex colour carries the unbent normal (top or side), and the
// top is painted from three directions so a slope doesn't stretch the pattern.
uniform bool draped = false;
varying vec3 wn;      // the bent surface's normal, world
varying vec3 dn;      // the same, the block's own axes
varying vec3 ln;      // the land's normal under it, world (a bent block's: worked back from how its normal was bent)

vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	return (n2(p) * 0.5 + n2(p * 2.03 + vec2(5.2, 1.3)) * 0.25 + n2(p * 4.1 + vec2(1.7, 9.2)) * 0.125) / 0.875;
}
// x: distance to the nearest point, y: distance to the nearest cell edge, z: the cell's random value
vec3 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(h2(i + g), h2(i + g + 19.1)) * 0.8 + 0.1;
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = h2(i + g + 3.3); } else if (d < d2) { d2 = d; }
	}
	return vec3(d1, d2 - d1, id);
}

// ---- top surfaces: colour (linear) and a small height for the bump ----
void grass_top(vec2 p, out vec3 c, out float h) {
	float pat = fbm(p * 0.45);
	c = mix(lin(vec3(0.22, 0.42, 0.13)), lin(vec3(0.36, 0.58, 0.19)), smoothstep(0.3, 0.72, pat));
	c = mix(c, lin(vec3(0.52, 0.6, 0.25)), smoothstep(0.6, 0.85, fbm(p * 0.2 + 7.0)) * 0.5);
	// blades: a fine stipple of light and dark blade tips
	float bl = h2(floor(p * 55.0)) * 0.5 + h2(floor(p * 23.0 + 0.5)) * 0.3 + n2(p * 9.0) * 0.2;
	c *= 0.8 + 0.38 * bl;
	h = bl * 0.004;
#ifndef LOW
	vec3 k = cells(p * 2.6 + 11.0);         // clover clumps and tiny flowers
	float clump = smoothstep(0.42, 0.2, k.x) * step(0.72, k.z) * step(k.z, 0.9);
	c = mix(c, lin(vec3(0.30, 0.55, 0.20)) * (0.85 + 0.3 * bl), clump * 0.55);
	if (k.z > 0.94) {
		float r = smoothstep(0.075, 0.045, k.x);
		vec3 fc = k.z > 0.975 ? lin(vec3(1.0, 0.88, 0.35)) : lin(vec3(0.97, 0.96, 1.0));
		c = mix(c, fc, r);
		h += r * 0.004;
	}
#endif
}

// How many metres one pixel covers here (worked out once at the top of fragment(), where every pixel of a quad runs it:
// taken inside a branch, the slopes came out as garbage stripes): detail finer than that is drawn as its own average,
// so it can't shimmer.
varying float pxm;
float px_m(vec2 p) { return pxm; }

// Moss (the bottom of the grass slider): cushions of two or three sizes packed together, each a mass of tiny shoots,
// bright on top and dark in the folds, two mosses growing through each other and the odd golden patch.
void moss_top(vec2 p, out vec3 c, out float h) {
	float two = smoothstep(0.44, 0.6, fbm(p * 0.6 + 21.0));
	vec2 q = p + (vec2(fbm(p * 1.7), fbm(p * 1.7 + 5.7)) - 0.5) * 0.5;
	float roll = fbm(q * 1.8);                                 // the moss's own hummocks, rolling into each other
	vec3 a = cells(q * 3.0);
	float big = (1.0 - a.x * a.x) * 0.55 + roll * 0.6;
	vec3 dark = mix(lin(vec3(0.11, 0.2, 0.05)), lin(vec3(0.08, 0.19, 0.08)), two);
	vec3 mid = mix(lin(vec3(0.26, 0.4, 0.09)), lin(vec3(0.17, 0.35, 0.11)), two);
	vec3 pale = mix(lin(vec3(0.46, 0.58, 0.16)), lin(vec3(0.32, 0.5, 0.18)), two);
	float lump;
	float tip = 0.45;
#ifndef LOW
	vec3 b = cells(q * 9.0 + 3.0);
	lump = 1.0 - b.x * b.x;
	float px = px_m(p);
	vec3 s = cells(p * 62.0);                                  // the shoots, seen end on
	float near = 1.0 - smoothstep(0.25, 0.8, px * 62.0);
	tip = mix(0.45, (1.0 - smoothstep(0.05, 0.62, s.x)) * (0.6 + 0.5 * s.z), near);
	h = big * 0.02 + lump * 0.006 * (0.5 + b.z) + tip * 0.0025 * near;
#else
	lump = n2(q * 9.0);
	h = 0.0;
#endif
	float up = clamp(big * 0.75 + lump * 0.3 - 0.1, 0.0, 1.0);
	c = mix(dark, mid, smoothstep(0.0, 0.55, up));
	c = mix(c, pale, smoothstep(0.5, 1.0, up) * 0.55 * (0.6 + 0.6 * a.z));
	c = mix(c, lin(vec3(0.5, 0.5, 0.17)), smoothstep(0.64, 0.82, fbm(p * 0.9 + 40.0)) * up * 0.4);
	c *= 0.68 + 0.65 * tip;
}

// A lawn kept short (Dec 22, like a golf course): dense, even, bright; only the finest nap of blade tips, no clover, no straw.
void kempt_top(vec2 p, out vec3 c, out float h) {
	c = mix(lin(vec3(0.23, 0.53, 0.13)), lin(vec3(0.29, 0.61, 0.17)), smoothstep(0.25, 0.75, fbm(p * 0.35 + 3.0)));
	h = 0.0;
	float nap = 0.5;
#ifndef LOW
	float px = px_m(p);
	float near = 1.0 - smoothstep(0.004, 0.014, px);    // (finer than a pixel: its own average)
	if (near > 0.0) {
		// blades lying three ways, each a short streak
		float a = n2(vec2(p.x * 150.0 + p.y * 40.0, p.y * 46.0 - p.x * 12.0));
		float b = n2(vec2(p.y * 140.0 - p.x * 60.0, p.x * 44.0 + p.y * 19.0) + 31.0);
		float d = n2(vec2((p.x - p.y) * 105.0, (p.x + p.y) * 33.0) + 67.0);
		float bl = max(a, max(b, d) * 0.92);
		nap = mix(0.5, smoothstep(0.35, 0.95, bl), near);
		h = nap * 0.0018 * near;
	}
	nap += (fbm(p * 7.0) - 0.5) * 0.22;                  // (a soft unevenness that carries on further off)
#endif
	c *= 0.84 + 0.32 * nap;
	c = mix(c, c * vec3(1.18, 1.06, 0.85), smoothstep(0.55, 0.9, nap) * 0.4);
}

// The grass at any point of the slider (g: `grow`). 0 is the lawn as it always was.
void grass_grow_top(float g, vec2 p, out vec3 c, out float h) {
	if (g > 1.1) { kempt_top(p, c, h); return; }
	grass_top(p, c, h);
	if (g < -0.001) {                      // the moss closes over it in patches
		vec3 cm; float hm;
		moss_top(p, cm, hm);
		float n = fbm(p * 1.6 + 3.0) * 0.75 + n2(p * 11.0) * 0.25;
		float m = smoothstep(n - 0.14, n + 0.14, -g * 1.3 - 0.15);
		c = mix(c, cm, m);
		h = mix(h, hm, m);
	} else if (g > 0.001) {                // shaded by the long grass, last year's straw in it
		float n = fbm(p * 1.1 + 9.0);
		vec3 deep = mix(lin(vec3(0.25, 0.42, 0.13)), lin(vec3(0.45, 0.52, 0.2)), smoothstep(0.35, 0.75, n));
		c = mix(c, deep * (0.8 + 0.35 * fbm(vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6) * vec2(9.0, 3.0))), 0.6 * g);
	}
}

// ---- marble (28) and granite (29) tiles, polished ----
// A vein: where a wave bent by the noise `warp` crosses zero; `f` waves a metre, `w` its half width (of a wave), `soft`
// its blur. (The wave keeps the line thin wherever it runs, where a level line of the noise itself swelled into blobs.)
float vein(float x, float f, float w, float soft) {
	float s = abs(sin(x * f));
	return 1.0 - smoothstep(w, w + soft, s);
}

// q: metres on the slab the tile was cut from. st: TILES' place (white, cream, black, green, rose).
vec3 marble_col(vec2 q, int st, float px) {
	vec2 w = vec2(fbm(q * 0.9 + 1.3), fbm(q * 0.9 + 8.1)) - 0.5;
	float base = fbm(q * 1.3 + w * 1.2);
	float turb = base * 1.6 + fbm(q * 3.7 + 11.0) * 0.45 + n2(q * 9.0) * 0.08;
	float along = q.x * 0.55 + q.y * 0.83;                                   // (veins run mostly one way, slanting)
	float vein_rate = 1.2;
#ifndef LOW
	turb += (fbm(q * 7.5 + 2.0) - 0.5) * 0.3 * (1.0 - smoothstep(0.004, 0.015, px));   // (crinkled close to)
	// how fast the vein's wave climbs here, so a line keeps its width in metres where the swirl flattens it
	// (it would swell into puddles there), from its main swirl a couple of centimetres either way
	vec2 d = vec2(0.55 + (fbm((q + vec2(0.02, 0.0)) * 1.3 + w * 1.2) - base) * 88.0, 0.83 + (fbm((q + vec2(0.0, 0.02)) * 1.3 + w * 1.2) - base) * 88.0);
	vein_rate = max(length(d), 0.35);
#endif
	float cloud = fbm(q * 1.6 + w * 1.4 + 4.0);
	float show = smoothstep(0.32, 0.62, fbm(q * 0.8 + 17.0));              // where they come up to the face
	float soft = 0.015 + px * 5.0;
	float ph = along + turb * 1.1;
	float dist = abs(sin(ph * 2.3)) / (2.3 * vein_rate);                        // metres to the vein's middle (near it)
	float hw = 0.0015 + 0.0065 * show;
	float sm = 0.0012 + px * 1.2;
	// (blurred as a pixel grows, and fainter by as much, so a far floor keeps the same share of vein and doesn't blot)
	float bold = (1.0 - smoothstep(hw, hw + sm, dist)) * (0.15 + 0.85 * show) * min(1.0, (hw + 0.003) / (hw + sm));
	float fine = 0.0;
	float halo = (1.0 - smoothstep(0.004, 0.05, dist)) * show * 0.6;
#ifndef LOW
	float a2 = q.x * 0.9 - q.y * 0.4;                                        // a crossing family of thin cracks
	float t2 = fbm(q * 2.4 + 30.0 + w * 2.0) * 2.2 + n2(q * 14.0) * 0.12;
	fine = vein(a2 + t2, 3.1, 0.02, soft * 1.4) * smoothstep(0.45, 0.7, fbm(q * 1.1 + 60.0));
	fine += vein(along * 1.9 + turb * 2.4 + 5.0, 4.0, 0.015, soft * 1.6) * 0.6 * smoothstep(0.4, 0.7, cloud);
	fine *= 1.0 - smoothstep(0.004, 0.02, px);
#endif
	vec3 c;
	if (st == 1) {            // cream: warm clouds, thin tea-brown veins
		c = mix(lin(vec3(0.91, 0.85, 0.74)), lin(vec3(0.83, 0.74, 0.6)), smoothstep(0.35, 0.7, cloud));
		c = mix(c, lin(vec3(0.76, 0.64, 0.5)), halo * 0.35);
		c = mix(c, lin(vec3(0.6, 0.44, 0.3)), bold * 0.6);
		c = mix(c, lin(vec3(0.66, 0.52, 0.38)), fine * 0.4);
	} else if (st == 2) {     // black, white lightning through it and a little gold
		c = lin(vec3(0.07, 0.068, 0.075)) * (0.8 + 0.5 * cloud);
		c = mix(c, lin(vec3(0.3, 0.3, 0.31)), halo * 0.25);
		c = mix(c, lin(vec3(0.9, 0.89, 0.86)), bold * 0.85);
		c = mix(c, mix(lin(vec3(0.75, 0.74, 0.72)), lin(vec3(0.78, 0.58, 0.3)), smoothstep(0.48, 0.58, cloud)), fine * 0.7);
	} else if (st == 3) {     // deep green, paler and netted
		c = mix(lin(vec3(0.07, 0.2, 0.14)), lin(vec3(0.17, 0.36, 0.25)), smoothstep(0.3, 0.7, cloud));
		c = mix(c, lin(vec3(0.3, 0.5, 0.38)), halo * 0.4);
		c = mix(c, lin(vec3(0.75, 0.86, 0.78)), bold * 0.7);
		c = mix(c, lin(vec3(0.55, 0.72, 0.6)), fine * 0.75);
	} else if (st == 4) {     // rose: burgundy veins, milky clouds
		c = mix(lin(vec3(0.86, 0.66, 0.6)), lin(vec3(0.94, 0.83, 0.78)), smoothstep(0.35, 0.65, cloud));
		c = mix(c, lin(vec3(0.75, 0.5, 0.47)), halo * 0.35);
		c = mix(c, lin(vec3(0.5, 0.22, 0.22)), bold * 0.6);
		c = mix(c, lin(vec3(0.98, 0.94, 0.9)), fine * 0.65);
	} else {                  // white: soft grey clouds drawn out along slate-grey veins
		c = mix(lin(vec3(0.94, 0.935, 0.925)), lin(vec3(0.82, 0.83, 0.845)), smoothstep(0.45, 0.8, cloud) * 0.8);
		c = mix(c, lin(vec3(0.7, 0.72, 0.76)), halo * 0.7);
		c = mix(c, lin(vec3(0.42, 0.44, 0.48)), bold * 0.75);
		c = mix(c, lin(vec3(0.6, 0.62, 0.66)), fine * 0.5);
	}
	return c;
}

// st: grey, black, pink, brown and gold. Interlocking crystals of three or four minerals, clotted together, each scale
// handing over to the next as it gets too fine to draw.
vec3 granite_col(vec2 q, int st, float px) {
	vec3 felds = lin(vec3(0.74, 0.73, 0.71)); vec3 quartz = lin(vec3(0.5, 0.5, 0.52)); vec3 mica = lin(vec3(0.1, 0.1, 0.11)); vec3 spark = lin(vec3(0.9, 0.89, 0.87));
	if (st == 1) { felds = lin(vec3(0.15, 0.15, 0.16)); quartz = lin(vec3(0.24, 0.24, 0.26)); mica = lin(vec3(0.04, 0.04, 0.045)); spark = lin(vec3(0.55, 0.56, 0.6)); }
	else if (st == 2) { felds = lin(vec3(0.82, 0.55, 0.47)); quartz = lin(vec3(0.62, 0.58, 0.56)); mica = lin(vec3(0.14, 0.12, 0.12)); spark = lin(vec3(0.92, 0.8, 0.74)); }
	else if (st == 3) { felds = lin(vec3(0.62, 0.45, 0.27)); quartz = lin(vec3(0.38, 0.29, 0.2)); mica = lin(vec3(0.08, 0.065, 0.05)); spark = lin(vec3(0.86, 0.7, 0.42)); }
	float drift = fbm(q * 1.4 + 6.0);
	vec3 k = cells(q * 18.0 + vec2(drift) * 2.0);            // clots, 5 cm or so: more of one mineral than another
	float clot = k.z + (drift - 0.5) * 0.5;
	vec3 mean = (felds * 0.5 + quartz * 0.28 + mica * 0.16 + spark * 0.06) * 0.97;   // (what the crystals average out to)
	// the clots, still there when the crystals are too small to draw, fading in their turn
	vec3 c = mean * mix(0.88 + 0.24 * k.z, 1.0, smoothstep(0.3, 1.0, px * 18.0));
#ifndef LOW
	vec3 a = cells(q * 70.0);
	vec3 b = cells(q * 160.0 + 9.0);
	float m = a.z * 0.75 + (1.0 - clot) * 0.3 - 0.02;
	vec3 g = m < 0.17 ? mica : m < 0.45 ? quartz : m < 0.93 ? felds : spark;
	g *= 0.86 + 0.24 * smoothstep(0.0, 0.3, a.y) * fract(a.z * 13.0);
	vec3 g2 = b.z < 0.15 ? mica : b.z < 0.5 ? quartz : b.z < 0.94 ? felds : spark;
	g = mix(g, g2, step(0.6, fract(a.z * 7.7)) * (1.0 - smoothstep(0.4, 1.0, px * 160.0)));
	c = mix(g, c, smoothstep(0.3, 0.9, px * 70.0));
#endif
	return c * (0.92 + 0.16 * drift);
}

vec3 tile_stone(int k, vec2 q, float odd, float px) {
	if (k == 28) { return marble_col(q * 0.75, stone_look == 5 ? (odd > 0.5 ? 2 : 0) : stone_look, px); }
	return granite_col(q, stone_look == 4 ? (odd > 0.5 ? 1 : 0) : stone_look, px);
}

// The floor: tiles half a metre across, or as near as fits a whole number of them each way, each cut from its own part of
// the slab (turned and shifted, so no two are alike), with a hair-thin grout line. Measured from the block's own corner.
const float TILE_FACE = 0.012;
void tile_top(int k, out vec3 c, out float h) {
	vec2 b = floor(bs * 200.0 + 0.5) / 200.0;   // (UV2 wobbles in its last bits across a face: each tile's dice must not)
	vec2 o = op.xz + b * 0.5;
	vec2 n = max(vec2(1.0), floor(b / 0.5 + 0.5));
	vec2 ts = b / n;
	vec2 id = clamp(floor(o / ts), vec2(0.0), n - 1.0);
	vec2 q = o - id * ts;
	vec2 e = min(q, ts - q);
	float px = px_m(op.xz);
	float r1 = h2(id + b * 1.7 + 0.31);
	float r2 = h2(id * 1.3 + b * 0.7 + 7.7);
	vec2 s = q - ts * 0.5;
	if (r1 > 0.5) { s = -s; }
	if (r2 > 0.6) { s = vec2(s.y, -s.x); }
	s += vec2(floor(r1 * 37.0), floor(r2 * 41.0)) * 1.37 + 3.0;
	c = tile_stone(k, s, mod(id.x + id.y, 2.0), px) * (0.95 + 0.1 * fract(r1 * 9.7));
	float aa = max(px * 0.75, 0.0005);
	vec2 g2 = (1.0 - smoothstep(vec2(0.0016 - aa), vec2(0.0016 + aa), e)) * clamp(0.0045 / max(px, 0.0001), 0.0, 1.0);
	float g = max(g2.x, g2.y);
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	// grout a shade darker than a pale stone, paler than a dark one; the tile's polished arris catches a little shadow
	vec3 grout = k == 28 ? mix(lin(vec3(0.36, 0.35, 0.33)), lin(vec3(0.66, 0.65, 0.62)), smoothstep(0.08, 0.5, lum)) : mix(lin(vec3(0.45, 0.44, 0.42)), lin(vec3(0.3, 0.29, 0.28)), smoothstep(0.1, 0.4, lum));
	float edge = min(e.x, e.y);
	c *= 1.0 - 0.18 * (1.0 - smoothstep(0.0016, 0.0045, edge)) * clamp(0.003 / max(px, 0.0001), 0.0, 1.0);
	c = mix(c, grout, g);
	h = TILE_FACE - g * 0.0009;
}

void soil_top(vec2 p, float ac, out vec3 c, out float h, bool furrows) {
	float big = fbm(p * 0.6);
	c = mix(lin(vec3(0.33, 0.22, 0.14)), lin(vec3(0.46, 0.32, 0.21)), smoothstep(0.3, 0.75, big));
	h = 0.0;
	if (furrows) {
		float wob = (n2(p * 1.3) - 0.5) * 0.12;
		float r = 0.5 + 0.5 * cos((ac + wob) * 6.2832 / 0.42);     // ridges every 42 cm
		h += r * 0.05;
		c *= mix(0.6, 1.15, r);                                // damp dark troughs, dry ridge tops
	}
#ifndef LOW
	vec3 k = cells(p * 9.0);                                   // clods: rounded lumps
	float clod = smoothstep(0.75, 0.15, k.x) * step(0.35, k.z);
	h += clod * (0.008 + 0.01 * k.z);
	c *= 0.8 + 0.3 * clod;
	vec3 k2 = cells(p * 30.0 + 5.0);                           // crumbs
	float cr = smoothstep(0.6, 0.1, k2.x);
	c *= 0.84 + 0.22 * cr;
	h += cr * 0.003;
	// a few pale pebbles
	if (k2.z > 0.97) { float pb = smoothstep(0.3, 0.2, k2.x); c = mix(c, lin(vec3(0.52, 0.47, 0.4)), pb); h += pb * 0.004; }
#else
	c *= 0.82 + 0.3 * n2(p * 14.0);
#endif
}

void gravel_top(vec2 p, out vec3 c, out float h) {
#ifndef LOW
	vec3 k = cells(p * 17.0);
	vec3 k2 = cells(p * 37.0 + 3.7);
	float in1 = smoothstep(0.0, 0.1, k.y) * smoothstep(0.62, 0.4, k.x);
	float in2 = smoothstep(0.0, 0.14, k2.y) * smoothstep(0.65, 0.35, k2.x);
	vec3 pc = mix(lin(vec3(0.6, 0.6, 0.59)), lin(vec3(0.68, 0.63, 0.54)), smoothstep(0.35, 0.65, k.z));
	pc = mix(pc, lin(vec3(0.45, 0.45, 0.46)), step(0.82, k.z));
	pc = mix(pc, lin(vec3(0.82, 0.78, 0.7)), step(0.93, k.z));
	vec3 small = mix(lin(vec3(0.46, 0.45, 0.43)), lin(vec3(0.6, 0.56, 0.5)), k2.z) * (0.35 + 0.65 * in2);
	float dome = sqrt(in1);
	c = mix(small * 0.8, pc * (0.65 + 0.5 * (0.6 - k.x)), in1);
	h = dome * 0.012 + in2 * 0.004;
	c *= 0.9 + 0.2 * n2(p * 60.0);
#else
	float a = n2(p * 26.0);
	float b = n2(p * 61.0);
	c = mix(lin(vec3(0.42, 0.41, 0.39)), lin(vec3(0.7, 0.66, 0.58)), a * 0.6 + b * 0.4);
	h = 0.0;
#endif
}

// Mulch (Sara, Nov 28: "needs to have the mulch refined"; it was two layers of big blocky chips): shredded bark,
// three layers of small slivers lying every which way, darker underneath, each with its grain, the odd pale
// dry one on top.
void mulch_top(vec2 p, out vec3 c, out float h) {
	c = lin(vec3(0.16, 0.085, 0.055)) * (0.75 + 0.4 * fbm(p * 0.8));
	h = 0.0;
#ifndef LOW
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float ang = 0.6 + fk * 1.05;
		vec2 d = vec2(cos(ang), sin(ang));
		vec2 q = vec2(dot(p, d), dot(p, vec2(-d.y, d.x)));
		vec3 a = cells(vec2(q.x * 15.0, q.y * 44.0) + fk * 13.7);
		float in_chip = smoothstep(0.0, 0.16, a.y) * step(0.22 + 0.12 * fk, a.z);
		vec3 col = mix(lin(vec3(0.22, 0.12, 0.075)), lin(vec3(0.5, 0.31, 0.18)), fract(a.z * 5.3));
		col = mix(col, lin(vec3(0.63, 0.46, 0.31)), step(0.9, fract(a.z * 11.7)) * 0.7);
		col *= 0.8 + 0.3 * n2(vec2(q.x * 140.0, q.y * 30.0));
		col *= 0.72 + 0.14 * fk;
		c *= 1.0 - 0.3 * smoothstep(0.3, 0.0, a.y) * step(0.22 + 0.12 * fk, a.z) * (1.0 - in_chip);   // its shadow edge
		c = mix(c, col, in_chip);
		h = max(h, in_chip * (0.003 + 0.004 * fk));
	}
#else
	c *= 0.75 + 0.45 * n2(vec2(p.x * 30.0, p.y * 70.0));
#endif
}

void bed_top(vec2 p, out vec3 c, out float h) {        // rich dark garden soil
	c = mix(lin(vec3(0.2, 0.13, 0.09)), lin(vec3(0.3, 0.2, 0.13)), fbm(p * 0.9));
	h = 0.0;
#ifndef LOW
	vec3 k = cells(p * 14.0);
	float cr = smoothstep(0.7, 0.15, k.x);
	c *= 0.75 + 0.35 * cr + 0.12 * k.z;
	h = cr * 0.006 * (0.5 + k.z);
	vec3 k2 = cells(p * 40.0 + 2.0);
	c *= 0.88 + 0.18 * smoothstep(0.6, 0.2, k2.x);
#else
	c *= 0.8 + 0.3 * n2(p * 20.0);
#endif
}

void sand_top(vec2 p, out vec3 c, out float h) {
	float w = fbm(p * 0.35) * 2.5;
	float rip = 0.5 + 0.5 * sin((p.x * 0.8 + p.y * 0.35 + w) * 6.2832 / 0.11);
	rip *= smoothstep(0.35, 0.7, fbm(p * 0.9 + 3.0));          // ripples only in patches
	c = mix(lin(vec3(0.82, 0.72, 0.5)), lin(vec3(0.92, 0.84, 0.63)), fbm(p * 0.7));
	c *= 0.96 + 0.06 * rip;
	h = rip * 0.004 + n2(p * 6.0) * 0.006;
	float g = h2(floor(p * 160.0));
	c *= 0.9 + 0.18 * g;
	c = mix(c, lin(vec3(0.5, 0.45, 0.4)), step(0.985, g) * 0.6);
}

// The road pieces' asphalt (KayKit City's road grey, sampled from its texture) and concrete.
// (Sara, Nov 28: "make the parking lot texture and color match the street pieces". The road pieces are that flat
// grey with soft darker patches of wear and next to no grain; this had a salt-and-pepper aggregate over it that
// made it paler and busier than the road beside it.)
// the AI picture's colour and height at p (metres); a slow brightness drift so its repeats don't line up
vec3 ai_c(vec2 p) { return texture(ai_col, p / ai_tile).rgb * (0.9 + 0.2 * fbm(p * 0.31 + 3.7)); }
float ai_hh(vec2 p) { return texture(ai_h, p / ai_tile).r * ai_depth; }

// Playground bark chips (Dec 22): flat pale chips 3 to 8 cm long lying every which way, three deep, with the dark showing
// down between them. Each layer has one chip to a square, turned and shifted its own way; a chip never reaches past the next
// square, so the nine round a point are all that can cover it. (A picture in AI's table under "bark_chips" would replace it.)
vec3 chip_col(float r) {
	vec3 c = mix(lin(vec3(0.70, 0.53, 0.35)), lin(vec3(0.80, 0.61, 0.38)), smoothstep(0.0, 0.3, r));   // tan to honey
	c = mix(c, lin(vec3(0.88, 0.77, 0.59)), smoothstep(0.42, 0.5, r));   // fresh and pale
	c = mix(c, lin(vec3(0.60, 0.42, 0.27)), smoothstep(0.62, 0.66, r));  // brown
	c = mix(c, lin(vec3(0.64, 0.58, 0.50)), smoothstep(0.80, 0.83, r));  // weathered grey
	return mix(c, lin(vec3(0.41, 0.27, 0.18)), smoothstep(0.91, 0.93, r));   // bark still on it
}
void chips_top(vec2 p, out vec3 c, out float h) {
	if (ai_tile > 0.0) { c = ai_c(p); h = ai_hh(p); return; }
	float broad = fbm(p * 0.6 + 5.0);
	vec3 far = lin(vec3(0.635, 0.485, 0.325)) * (0.86 + 0.28 * broad);   // (what it all comes to from further off)
#ifndef LOW
	float px = px_m(p);
	float near = 1.0 - smoothstep(0.014, 0.04, px);
	// chips and clumps as light and dark specks, each size until it is finer than a pixel, so it never turns to plain sand
	far *= 1.0 + (n2(vec2(p.x * 23.0 + p.y * 9.0, p.y * 25.0 - p.x * 8.0)) - 0.5) * 1.1 * (1.0 - smoothstep(0.03, 0.07, px))
			+ (n2(vec2(p.x * 9.0 - p.y * 4.0, p.y * 10.0 + p.x * 3.0) + 13.0) - 0.5) * 0.7 * (1.0 - smoothstep(0.06, 0.16, px))
			+ (n2(p * 3.7 + 29.0) - 0.5) * 0.32 * (1.0 - smoothstep(0.15, 0.4, px));
	c = far;
	h = 0.004;
	if (near <= 0.0) { return; }
	c = lin(vec3(0.21, 0.135, 0.085)) * (0.55 + 0.9 * n2(p * 70.0));     // crumbs and shade at the bottom
	h = 0.0;
	float soft = 0.0008 + px * 0.6;
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float cell = 0.052 + 0.006 * fk;
		float ca = cos(0.4 + fk * 1.1);
		float sa = sin(0.4 + fk * 1.1);
		vec2 g = vec2(p.x * ca + p.y * sa, p.y * ca - p.x * sa) / cell + fk * 17.3;
		vec2 i0 = floor(g);
		for (int y = -1; y <= 1; y++)
		for (int x = -1; x <= 1; x++) {
			vec2 id = i0 + vec2(float(x), float(y));
			float r = h2(id + fk * 7.7);
			float r2 = h2(id + 31.7 + fk * 3.1);
			vec2 d = (g - id - 0.5 - (vec2(r, r2) - 0.5) * 0.7) * cell;
			float a = fract(r * 41.3 + r2 * 7.1) * 6.2832;
			vec2 q = vec2(d.x * cos(a) + d.y * sin(a), d.y * cos(a) - d.x * sin(a));   // along the chip, across it
			float hl = 0.016 + 0.021 * fract(r2 * 13.7);                 // half its length, half its width
			float hw = 0.0065 + 0.0085 * fract(r * 17.9);
			// broken ends, and sides that aren't quite parallel
			float e = max(abs(q.x + q.y * (r - 0.5) * 1.4) - hl + (n2(vec2(q.y * 260.0, r * 90.0)) - 0.5) * 0.004,
					abs(q.y) - hw * (1.0 + (r2 - 0.5) * 0.5 * q.x / hl));
			c *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.007, e));          // its shadow on what lies under it
			float on_chip = 1.0 - smoothstep(-soft, soft, e);
			if (on_chip > 0.0) {
				float grain = n2(vec2(q.x * 34.0 + r * 50.0, q.y * 620.0)) * 0.6 + n2(vec2(q.x * 12.0, q.y * 210.0 + r2 * 40.0)) * 0.4;
				grain = mix(grain, 0.5, smoothstep(0.0012, 0.004, px));
				vec3 col = chip_col(fract(r * 7.3 + r2 * 3.9)) * (0.72 + 0.56 * grain);
				col *= 0.70 + 0.15 * fk + 0.16 * (r2 - 0.5);             // (the deeper, the darker)
				col *= 1.0 + 0.22 * smoothstep(0.004, 0.0, abs(e + 0.002)) * (fract(a) - 0.4);   // an edge caught by the light, or not
				c = mix(c, col, on_chip);
				float tilt = (q.x / hl) * (r - 0.5) * 0.008 + (q.y / hw) * (r2 - 0.5) * 0.004;
				h = mix(h, 0.004 + 0.005 * fk + tilt + grain * 0.0008, on_chip);
			}
		}
	}
	c = mix(far, c * (0.9 + 0.22 * broad), near);
	h = mix(0.008, h, near);
#else
	c = far * (0.62 + 0.4 * n2(vec2(p.x * 31.0 + p.y * 9.0, p.y * 24.0 - p.x * 7.0)) + 0.36 * n2(vec2(p.y * 45.0 - p.x * 14.0, p.x * 21.0) + 9.0));
	h = 0.0;
#endif
}

vec3 asphalt_col(vec2 pw) {
	if (ai_tile > 0.0) {
		return ai_c(pw) * (1.0 - 0.1 * smoothstep(0.55, 0.8, fbm(pw * 1.3 + 17.0)));   // (worn, oily patches)
	}
	vec3 c = lin(vec3(0.431, 0.463, 0.482)) * (0.8 + 0.2 * fbm(pw * 0.45));
	c *= 1.0 - 0.14 * smoothstep(0.55, 0.8, fbm(pw * 1.3 + 17.0));              // worn, oily patches
	return c * (0.97 + 0.05 * h2(floor(pw * 90.0)));                           // the faintest grain
}

// the white (or blue) stall paint; `w` is a line's half width
float stripe(float d, float w) { return 1.0 - smoothstep(w - 0.008, w + 0.008, d); }
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// Parking (kinds 6, 7, 8), measured from the block's corner (object space, so it turns with the block):
//   6 a lot: stalls 2.6 m wide from 0.5 m in at each end, a row at the back (and one at the front too if
//     it's 10.5 m deep or more); 7 one spot: half a line on each side (two spots side by side make one line);
//   8 accessible spots: two 2.6 m spots with a hatched access aisle between them (one spot and its aisle on a piece
//     under 6.4 m wide), a blue square with the wheelchair sign in each, the aisle edged in blue.
void parking_top(out vec3 c, out float h) {
	vec2 q = op.xz + bs * 0.5;         // metres from the back-left corner
	vec2 pw = q + vec2(bs.x * 0.37, bs.y * 0.61) + op.y;
	c = asphalt_col(pw);
	h = ai_tile > 0.0 ? ai_hh(pw) : n2(pw * 40.0) * 0.003;
#ifndef LOW
	vec3 k = cells(pw * 0.5);
	float crack = smoothstep(0.03, 0.0, k.y) * smoothstep(0.6, 0.8, fbm(pw * 0.8 + 7.0));
	c *= 1.0 - crack * 0.45;
#endif
	vec3 white = lin(vec3(0.9, 0.9, 0.86));
	vec3 blue = lin(vec3(0.08, 0.3, 0.72));
	float paint = 0.0;
	float bpaint = 0.0;
	float in_stall = 0.0;   // where oil drips (and the stall's middle)
	vec2 sc = vec2(0.0);
	if (kind == 6) {
		float m = 0.5;
		float n = floor((bs.x - 2.0 * m) / 2.6 + 0.001);
		float rows = bs.y >= 10.5 ? 2.0 : 1.0;
		bool in_row = q.y <= 5.0 || (rows > 1.5 && q.y >= bs.y - 5.0);
		float x = q.x - m;
		float u = x - clamp(round(x / 2.6), 0.0, n) * 2.6;
		paint = in_row ? stripe(abs(u), 0.07) : 0.0;
		float stall = floor(x / 2.6);
		in_stall = (in_row && x > 0.0 && stall < n) ? 1.0 : 0.0;
		sc = vec2(m + (stall + 0.5) * 2.6, q.y < bs.y * 0.5 ? 2.6 : bs.y - 2.6);
	} else if (kind == 16) {
		// two rows of stalls nose to nose: a line down the middle, the stall lines running out from it both ways
		float m = 0.5;
		float n = floor((bs.y - 2.0 * m) / 2.6 + 0.001);
		float z = q.y - m;
		float u = z - clamp(round(z / 2.6), 0.0, n) * 2.6;
		bool in_x = q.x > 0.25 && q.x < bs.x - 0.25;
		bool in_z = z > -0.07 && z < n * 2.6 + 0.07;
		paint = in_x ? stripe(abs(u), 0.07) : 0.0;
		paint = max(paint, in_z ? stripe(abs(q.x - bs.x * 0.5), 0.07) : 0.0);
		float stall = floor(z / 2.6);
		in_stall = (in_x && z > 0.0 && stall < n) ? 1.0 : 0.0;
		sc = vec2(q.x < bs.x * 0.5 ? bs.x * 0.25 : bs.x * 0.75, m + (stall + 0.5) * 2.6);
	} else if (kind == 7) {
		bool in_row = q.y <= 5.0;
		paint = in_row ? max(stripe(q.x, 0.07), stripe(bs.x - q.x, 0.07)) : 0.0;
		in_stall = in_row ? 1.0 : 0.0;
		sc = vec2(bs.x * 0.5, 2.6);
	} else {
		// (Dec 20, the RL's picture: "make the accessible parking spots look like the example... just like the image".)
		// Spots as wide as the lot's (2.6 m between line middles) with lines as wide (14 cm), a blue square with the
		// white wheelchair sign toward each spot's open end, and the access aisle: a white outline (both long sides and
		// across both ends) with diagonal white stripes inside, edged on both long sides by a blue line just outside the
		// white. 6.4 m wide or more (new pieces: 7.2): two spots with the aisle between them, as in the picture; narrower
		// (older maps' 4.2 m pieces): one spot on the left, the aisle on its right.
		bool in_row = q.y <= 5.0;
		bool two = bs.x >= 6.4;
		float sw = min(2.6, bs.x);
		float lw = 0.07;
		float a0 = sw;                               // the aisle's blue lines' middles
		float a1 = two ? bs.x - 2.6 : bs.x - lw;
		float w0 = a0 + lw * 2.0 + 0.02;             // ...and its white lines' (2 cm of asphalt between blue and white)
		float w1 = a1 - lw * 2.0 - 0.02;
		float whites = max(stripe(q.x, lw), two ? stripe(bs.x - q.x, lw) : 0.0);   // the outer edges: half lines, like one spot's
		float blues = (q.x < w0 - lw || q.x > w1 + lw) ? max(stripe(abs(q.x - a0), lw), stripe(abs(q.x - a1), lw)) : 0.0;
		float in_aisle = step(w0, q.x) * step(q.x, w1);
		float outline = max(stripe(abs(q.x - w0), lw), stripe(abs(q.x - w1), lw));
		outline = max(outline, in_aisle * max(stripe(abs(q.y - lw), lw), stripe(abs(q.y - (5.0 - lw)), lw)));
		// the stripes: 45 degrees, rising toward the back as they cross to the right (the picture's), 0.45 m apart
		float hatch = stripe(abs(fract((q.x + q.y) / 0.64) - 0.5) * 0.64 * 0.7071, lw);
		hatch *= step(w0 + lw, q.x) * step(q.x, w1 - lw) * step(lw * 2.0, q.y) * step(q.y, 5.0 - lw * 2.0);
		paint = in_row ? max(max(whites, outline), hatch) : 0.0;
		bpaint = in_row ? blues : 0.0;
		bool right = two && q.x > bs.x * 0.5;
		in_stall = (in_row && (q.x < a0 || (two && q.x > a1))) ? 1.0 : 0.0;
		sc = vec2(right ? bs.x - sw * 0.5 : sw * 0.5, 2.6);
		// the sign: a 1.8 m blue square in the spot's middle, 0.45 m in from its open end; white on it the wheelchair
		// sign (the International Symbol of Access: head, back, arm, seat, the leg bent down to a foot, the wheel open
		// at its top right), reading from the lane (the figure's head toward the back of the spot)
		if (in_stall > 0.5) {
			vec2 p = (q - vec2(sc.x, 5.0 - 0.45 - 0.9)) / 0.9;   // -1..1 over the square
			float sq = step(max(abs(p.x), abs(p.y)), 1.0);
			vec2 s = p * vec2(1.0, -1.0) / 0.88;
			float head = length(s - vec2(-0.08, 0.66)) - 0.15;
			float body = min(seg(s, vec2(-0.2, 0.42), vec2(-0.14, -0.08)),          // the back
					seg(s, vec2(-0.17, 0.2), vec2(0.18, 0.2)));                     // the arm
			body = min(body, seg(s, vec2(-0.14, -0.08), vec2(0.3, -0.08)));        // the seat
			body = min(body, min(seg(s, vec2(0.3, -0.08), vec2(0.5, -0.56)), seg(s, vec2(0.5, -0.56), vec2(0.68, -0.56))));
			vec2 wc = s - vec2(-0.14, -0.34);
			float ang = atan(wc.y, wc.x);
			float gap = step(-0.15, ang) * step(ang, 1.35);                        // (open toward the seat and back)
			float wheel = abs(length(wc) - 0.46) + gap * 9.0;
			float sign_white = sq * max(max(stripe(wheel, 0.085), stripe(body, 0.085)), step(head, 0.0));
			bpaint = max(bpaint, sq * (1.0 - sign_white));
			paint = max(paint, sign_white);
		}
	}
	// oil stains in the middle of some stalls
	float oil = smoothstep(0.9, 0.2, length((q - sc) * vec2(1.0, 0.6)) + fbm(q * 3.0) * 0.5)
			* step(0.45, h2(vec2(floor(sc.x / 2.6), sc.y)));
	c = mix(c, lin(vec3(0.12, 0.12, 0.13)), oil * 0.55 * in_stall);
	float worn = 0.55 + 0.45 * smoothstep(0.25, 0.55, fbm(pw * 2.5));
	c = mix(c, blue, bpaint * worn);
	c = mix(c, white, paint * worn);
	h += max(paint, bpaint) * 0.001;
}

// Patch repairs on plain asphalt (Sara, Dec 13: "Add random patches of repaired asphalt to the plain asphalt block
// like you added to the street pieces"): refined_city.gd ROAD_SHADER's, the same 5 m world cells and dice, so a
// block laid beside the roads carries their patches on across the join and every screen draws the same ones. A
// darker, smoother rectangle with a tar-sealed seam.
void asphalt_patch(vec2 pw, inout vec3 c, inout float h) {
#ifndef LOW
	vec2 cell = floor(pw / 5.0);
	if (on.y < 0.5 || h2(cell + 0.37) <= 0.78) { return; }   // (the top only, not the cut sides)
	vec2 hs = vec2(0.5 + 1.1 * h2(cell + 4.1), 0.45 + 1.0 * h2(cell + 8.3));
	vec2 pc = (cell + 0.5) * 5.0 + (vec2(h2(cell + 1.7), h2(cell + 5.9)) - 0.5) * 1.5;
	vec2 bq = abs(pw - pc) - hs;
	float bd = length(max(bq, 0.0)) + min(max(bq.x, bq.y), 0.0) + (n2(pw * 6.0) - 0.5) * 0.03;
	float inside = 1.0 - smoothstep(-0.02, 0.0, bd);
	c = mix(c, c * vec3(0.8, 0.81, 0.83), inside);
	h = mix(h, h * 0.53, inside);
	float seal = (1.0 - smoothstep(0.015, 0.05 + 0.03 * n2(pw * 3.0), abs(bd))) * (0.55 + 0.45 * n2(pw * 9.0));
	c = mix(c, c * 0.5, seal * 0.8);
	h += seal * 0.0006;
#endif
}

// plain asphalt (9) and plain concrete (10): no markings at all
void plain_top(vec2 p, out vec3 c, out float h) {
	vec2 pw = op.xz + bs * 0.5 + vec2(bs.x * 0.37, bs.y * 0.61) + op.y;
	if (kind == 9) {
		c = asphalt_col(pw);
		h = ai_tile > 0.0 ? ai_hh(pw) : n2(pw * 40.0) * 0.003;
		asphalt_patch(p, c, h);
	} else if (ai_tile > 0.0) {
		c = ai_c(pw);
		h = ai_hh(pw);
	} else {
		c = lin(vec3(0.78, 0.78, 0.76)) * (0.9 + 0.12 * fbm(pw * 0.7)) * (0.96 + 0.06 * h2(floor(pw * 60.0)));
		h = n2(pw * 25.0) * 0.002;
	}
}

// ---- paving (kinds 11 to 14) and the sidewalk (15) ----
// One stone: `d` is how far in from its edge (metres), `rnd` its own random number, `jw` half the joint.
void stone(vec2 p, float d, float rnd, float jw, vec3 a, vec3 b, float dome, out vec3 c, out float h) {
	float in_s = smoothstep(jw, jw + 0.01, d);
	c = mix(a, b, fract(rnd * 7.3)) * (0.84 + 0.26 * rnd);
	c *= 0.9 + 0.16 * fbm(p * 3.5);
	c *= 0.95 + 0.09 * h2(floor(p * 80.0));
	c *= 0.86 + 0.14 * smoothstep(jw, jw + 0.06, d);          // dirt gathers along the edges
	vec3 joint = lin(vec3(0.27, 0.24, 0.2)) * (0.75 + 0.4 * n2(p * 40.0));
	c = mix(joint, c, in_s);
	h = in_s * (0.004 + dome * smoothstep(jw, jw + 0.05, d)) + in_s * n2(p * 22.0) * 0.0012;
}

// squared flagstones in courses 45 cm deep, each stone a different length
float flag_end(float i, float row) { return i * 0.62 + (h2(vec2(i, row)) - 0.5) * 0.3; }
void flag_top(vec2 p, out vec3 c, out float h) {
	if (ai_tile > 0.0) { c = ai_c(p); h = ai_hh(p); return; }
	float ch = 0.45;
	float row = floor(p.y / ch);
	float fy = p.y - row * ch;
	float x = p.x + h2(vec2(row, 7.0)) * 3.0;
	float i = floor(x / 0.62);
	float b0 = flag_end(i, row);
	float b1 = flag_end(i + 1.0, row);
	if (x < b0) { i -= 1.0; b1 = b0; b0 = flag_end(i, row); }
	else if (x > b1) { i += 1.0; b0 = b1; b1 = flag_end(i + 1.0, row); }
	float d = min(min(x - b0, b1 - x), min(fy, ch - fy));
	stone(p, d, h2(vec2(i, row) + 0.37), 0.008, lin(vec3(0.62, 0.6, 0.57)), lin(vec3(0.7, 0.64, 0.54)), 0.003, c, h);
}

// crazy paving: broken slabs fitted together
void crazy_top(vec2 p, out vec3 c, out float h) {
	if (ai_tile > 0.0) { c = ai_c(p); h = ai_hh(p); return; }
	vec3 k = cells(p * 1.9);
	stone(p, k.y * 0.26, k.z, 0.011, lin(vec3(0.6, 0.57, 0.52)), lin(vec3(0.72, 0.62, 0.5)), 0.003, c, h);
}

// Cobblestones (Sara, Nov 28: "look online to see what a cobblestone road looks like and then adjust the one you
// made": it was neat rows of little bricks). The real thing: rounded river stones of every size from a fist to a
// loaf, packed tight, no two alike, each a dome worn smooth on top, grey to brown, dark earth in the gaps.
void cobble_top(vec2 p, out vec3 c, out float h) {
	if (ai_tile > 0.0) { c = ai_c(p); h = ai_hh(p); return; }
	vec2 q = p + (vec2(n2(p * 3.1), n2(p * 3.1 + 7.7)) - 0.5) * 0.05;       // so no row or column shows
	vec3 k = cells(q * vec2(9.0, 7.5));
	float d = k.y * 0.062;                                                  // metres in from the stone's edge
	float rnd = k.z;
	vec3 grey = mix(lin(vec3(0.5, 0.5, 0.52)), lin(vec3(0.36, 0.37, 0.4)), fract(rnd * 3.7));
	vec3 warm = mix(lin(vec3(0.58, 0.5, 0.4)), lin(vec3(0.45, 0.34, 0.27)), fract(rnd * 5.1));
	vec3 a = mix(grey, warm, step(0.74, fract(rnd * 9.3)));
	stone(p, d, rnd, 0.007, a, a * 1.12, 0.0, c, h);
	float dome = smoothstep(0.007, 0.05, d);
	h = smoothstep(0.005, 0.012, d) * 0.004 + dome * 0.016;
	c *= 0.82 + 0.26 * dome;                                                // worn pale on top, dark down the sides
}

// brick pavers, herringbone: every brick two squares long, lying across the end of the last
void pavers_top(vec2 p, out vec3 c, out float h) {
	vec2 q = p / 0.105;
	vec2 o = floor(q);            // the brick's first square
	float m = mod(o.x - o.y, 4.0);
	vec2 sz = vec2(2.0, 1.0);
	if (m > 0.5 && m < 1.5) { o.x -= 1.0; }
	else if (m > 2.5) { sz = vec2(1.0, 2.0); }
	else if (m > 1.5) { o.y -= 1.0; sz = vec2(1.0, 2.0); }
	vec2 l = q - o;
	float d = min(min(l.x, sz.x - l.x), min(l.y, sz.y - l.y)) * 0.105;
	stone(p, d, h2(o + 0.23), 0.004, lin(vec3(0.64, 0.31, 0.22)), lin(vec3(0.5, 0.27, 0.2)), 0.0015, c, h);
}

// A concrete sidewalk, measured from the block's own corner: a tooled joint between slabs (spread evenly, as near
// 1.5 m as fits; a walk wider than about 2.7 m gets them lengthways too), a smooth trowelled margin beside every
// joint, a broom finish across the rest, the odd hairline crack and stain.
void sidewalk_top(out vec3 c, out float h) {
	vec2 q = op.xz + bs * 0.5;
	bool lx = bs.x >= bs.y;
	float len = lx ? bs.x : bs.y;
	float wid = lx ? bs.y : bs.x;
	float a = lx ? q.x : q.y;     // along the walk
	float b = lx ? q.y : q.x;     // across it
	float sa = len / max(1.0, floor(len / 1.5 + 0.5));
	float sb = wid / max(1.0, floor(wid / 1.8 + 0.5));
	float d = min(abs(a - floor(a / sa + 0.5) * sa), abs(b - floor(b / sb + 0.5) * sb));
	vec2 slab = vec2(floor(a / sa), floor(b / sb));
	float rnd = h2(slab + bs * 3.1);
	vec2 pw = q + vec2(bs.x * 0.37, bs.y * 0.61);
	c = lin(vec3(0.74, 0.735, 0.71)) * (0.93 + 0.1 * rnd) * (0.92 + 0.12 * fbm(pw * 0.9));
	if (ai_tile > 0.0) { c = ai_c(pw) * (0.95 + 0.08 * rnd); }   // (each slab poured on its own: a touch lighter or darker)
	float broom = n2(vec2(a * 260.0, b * 7.0));
	float margin = smoothstep(0.03, 0.045, d);
	c *= (1.0 + (broom - 0.5) * 0.1 * margin) * (0.95 + 0.05 * margin);
	float groove = 1.0 - smoothstep(0.004, 0.011, d);
	c = mix(c, lin(vec3(0.33, 0.33, 0.32)), groove * 0.85);
#ifndef LOW
	if (rnd > 0.72) {
		vec2 sp = vec2(a - slab.x * sa, b - slab.y * sb);
		float cr = abs(sp.x - sa * (0.3 + 0.4 * fract(rnd * 17.0)) - (n2(vec2(sp.y * 5.0, rnd * 40.0)) - 0.5) * 0.35);
		c *= 1.0 - 0.28 * (1.0 - smoothstep(0.0, 0.004, cr));
	}
	c = mix(c, c * vec3(0.8, 0.78, 0.74), smoothstep(0.62, 0.8, fbm(pw * 1.7 + 9.0)) * 0.6);
#endif
	h = -groove * 0.004 + (broom - 0.5) * 0.0012 * margin + smoothstep(0.0, 0.03, d) * 0.002;
	if (ai_tile > 0.0) { h += ai_hh(pw); }
}

// ---- hell (Ted, Dec 2) ----
// cinders and ash: grey-black ash drifted over clinker, the odd coal still alight (hell_glow says where)
void cinder_top(vec2 p, out vec3 c, out float h) {
	float a = fbm(p * 1.3);
	vec3 k = cells(p * 6.0);
	float lump = smoothstep(0.32, 0.12, k.x) * step(0.45, k.z);
	c = mix(lin(vec3(0.2, 0.19, 0.19)), lin(vec3(0.38, 0.36, 0.35)), a);
	c = mix(c, lin(vec3(0.08, 0.07, 0.07)) * (0.7 + 0.6 * k.z), lump);
	c *= 0.88 + 0.2 * n2(p * 30.0);
	h = lump * 0.012 + a * 0.008 + n2(p * 25.0) * 0.002;
}
// lava cracks: plates of black basalt, molten rock showing in the seams between them
void lava_top(vec2 p, out vec3 c, out float h) {
	vec3 k = cells(p * 1.4 + vec2(fbm(p * 0.8), fbm(p * 0.8 + 3.0)) * 0.4);
	float d = k.y / 1.4;
	float seam = 1.0 - smoothstep(0.015, 0.06, d);
	c = lin(vec3(0.11, 0.1, 0.1)) * (0.75 + 0.5 * fract(k.z * 5.3)) * (0.85 + 0.25 * n2(p * 18.0));
	c = mix(c, lin(vec3(0.16, 0.07, 0.04)), smoothstep(0.12, 0.02, d) * 0.7);   // scorched near the heat
	c = mix(c, lin(vec3(0.35, 0.08, 0.02)), seam);
	h = smoothstep(0.0, 0.08, d) * 0.02 + n2(p * 9.0) * 0.004;
}
// brimstone: crusts of yellow sulfur over grey grit, a few crystals, stains of orange round the vents
void brimstone_top(vec2 p, out vec3 c, out float h) {
	// (Dec 6: the crusts read as flat paint, so they thin out at their edges, the grit showing through, and
	// their yellow varies, deeper where they're thick)
	float cn = fbm(p * 1.7) + 0.12 * (n2(p * 14.0) - 0.5) + 0.06 * (n2(p * 41.0) - 0.5);
	float crust = smoothstep(0.48, 0.56, cn);
	float thick = smoothstep(0.5, 0.66, cn);
	vec3 k = cells(p * 9.0);
	crust *= 0.8 + 0.2 * smoothstep(0.0, 0.2, k.y);   // (crusts break into little plates)
	vec3 grit = lin(vec3(0.36, 0.35, 0.33)) * (0.85 + 0.3 * h2(floor(p * 90.0)));
	vec3 sul = mix(lin(vec3(0.64, 0.55, 0.2)), lin(vec3(0.86, 0.73, 0.17)), thick) * (0.88 + 0.18 * k.z) * (0.86 + 0.28 * fbm(p * 4.0 + 11.0));
	sul = mix(sul, grit, (1.0 - thick) * 0.55 * step(0.45, h2(floor(p * 60.0))));
	c = mix(grit, sul, crust);
	// (the orange stains are grainy, uneven deposits, not smooth washes)
	float stain = smoothstep(0.6, 0.75, fbm(p * 0.9 + 7.0) + 0.1 * (n2(p * 11.0) - 0.5));
	c = mix(c, lin(vec3(0.72, 0.36, 0.08)) * (0.8 + 0.4 * n2(p * 37.0)), stain * (0.42 + 0.3 * n2(p * 23.0 + 4.0)));
	c = mix(c, lin(vec3(0.98, 0.9, 0.4)), crust * smoothstep(0.15, 0.04, k.x) * step(0.6, k.z));
	h = crust * 0.01 + crust * smoothstep(0.15, 0.0, k.x) * 0.008 + n2(p * 30.0) * 0.002;
}
// a hell garden bed: black loam, ash dusted over it, a few coals
void hellbed_top(vec2 p, out vec3 c, out float h) {
	float a = fbm(p * 2.2);
	c = mix(lin(vec3(0.07, 0.05, 0.05)), lin(vec3(0.16, 0.09, 0.07)), a);
	c = mix(c, lin(vec3(0.32, 0.3, 0.3)), smoothstep(0.6, 0.75, fbm(p * 4.0 + 5.0)) * 0.6);
	vec3 k = cells(p * 14.0);
	float clod = smoothstep(0.35, 0.1, k.x);
	c *= 0.85 + 0.25 * clod * k.z;
	h = clod * 0.006 + a * 0.006;
}
// ---- natural floors to match the dirt and path models (Ted, Dec 3) ----
// The dungeon's earth floor: dry packed dirt mottled with damp dark patches and moss, scuffed pale, with
// small stones pressed in. `stones` = how stony (0..1), `weeds` = how much green.
void earth_top(vec2 p, float stones, float weeds, out vec3 c, out float h) {
	c = mix(lin(vec3(0.34, 0.27, 0.19)), lin(vec3(0.47, 0.38, 0.27)), smoothstep(0.3, 0.7, fbm(p * 0.5)));
	float damp = smoothstep(0.46, 0.6, fbm(p * 1.1 + 13.0));
	c = mix(c, lin(vec3(0.17, 0.13, 0.09)), damp * 0.75);
	float moss = smoothstep(0.58, 0.8, fbm(p * 0.9 + 41.0)) * (0.4 + weeds);
	c = mix(c, lin(vec3(0.27, 0.34, 0.13)) * (0.8 + 0.4 * n2(p * 20.0)), clamp(moss, 0.0, 0.85));
	h = (1.0 - damp) * 0.002;
#ifndef LOW
	vec3 k2 = cells(p * 26.0 + 5.0);                 // crumbs and grit
	float cr = smoothstep(0.55, 0.1, k2.x);
	c *= 0.8 + 0.3 * cr * (0.6 + 0.8 * k2.z);
	c = mix(c, lin(vec3(0.62, 0.56, 0.45)), step(0.9, h2(floor(p * 70.0))) * 0.45 * (1.0 - damp));
	h += cr * 0.002;
	vec3 k3 = cells(p * 11.0 + 2.0);                 // pale dry flakes on the surface
	float fl = smoothstep(0.3, 0.12, k3.x) * step(0.82, k3.z) * (1.0 - damp);
	c = mix(c, lin(vec3(0.56, 0.49, 0.38)), fl * 0.4);
	vec3 k = cells(p * (5.0 + stones * 2.0));        // stones pressed into it
	float st = smoothstep(0.32, 0.22, k.x) * step(1.0 - (0.12 + stones * 0.33), k.z);
	vec3 sto = mix(lin(vec3(0.2, 0.22, 0.19)), lin(vec3(0.32, 0.31, 0.28)), fract(k.z * 17.0));
	c = mix(c, sto * (0.7 + 0.6 * (0.32 - k.x) / 0.32), st);
	h += st * (0.32 - k.x) * 0.03;
#else
	c *= 0.85 + 0.25 * n2(p * 14.0);
#endif
}

// The graveyard's earth: dark red-brown, broken into lumps with cracks between, the odd white pebble.
void grave_earth_top(vec2 p, out vec3 c, out float h) {
	c = mix(lin(vec3(0.23, 0.15, 0.1)), lin(vec3(0.33, 0.22, 0.15)), smoothstep(0.3, 0.7, fbm(p * 0.7)));
	h = 0.0;
#ifndef LOW
	vec3 k = cells(p * 6.0 + vec2(fbm(p * 2.0), fbm(p * 2.0 + 7.0)) * 0.3);
	float lump = smoothstep(0.8, 0.15, k.x);                 // rounded clods, darker between them
	c *= 0.7 + 0.42 * lump * (0.85 + 0.3 * k.z);
	h += lump * 0.012;
	vec3 k2 = cells(p * 16.0 + 3.0);
	float cr = smoothstep(0.6, 0.1, k2.x);
	c *= 0.85 + 0.25 * cr;
	h += cr * 0.003;
	vec3 k3 = cells(p * 7.0 + 9.0);
	if (k3.z > 0.95) { float pb = smoothstep(0.13, 0.07, k3.x); c = mix(c, lin(vec3(0.82, 0.8, 0.76)), pb); h += pb * 0.006; }
#else
	c *= 0.82 + 0.3 * n2(p * 9.0);
#endif
}

// Stepping stones: big rounded grey flags with lichen on them, set in earth with moss in the joints.
void stones_path_top(vec2 p, out vec3 c, out float h) {
	vec2 w = vec2(fbm(p * 1.5), fbm(p * 1.5 + 4.0)) * 0.25;
	vec3 k = cells(p * 2.6 + w);
	float in1 = smoothstep(0.1, 0.18, k.y);
	vec3 st = mix(lin(vec3(0.33, 0.35, 0.35)), lin(vec3(0.45, 0.45, 0.43)), fract(k.z * 11.0));
	st *= 0.85 + 0.25 * fbm(p * 6.0 + k.z * 20.0);
	float lich = smoothstep(0.6, 0.8, fbm(p * 2.5 + k.z * 9.0));
	st = mix(st, lin(vec3(0.6, 0.67, 0.27)), lich * 0.55);
	float edge = min((k.y - 0.1) * 5.0, 1.0);
	vec3 gap;
	float gh;
	soil_top(p, 0.0, gap, gh, false);
	gap = mix(lin(vec3(0.16, 0.14, 0.12)) * (0.8 + 0.4 * gh * 80.0), lin(vec3(0.17, 0.27, 0.1)), smoothstep(0.4, 0.7, n2(p * 6.0)) * 0.6);
	c = mix(gap, st * (0.72 + 0.35 * edge), in1);
	h = in1 * (0.012 + 0.01 * edge) + gh * (1.0 - in1);
#ifndef LOW
	c *= 0.92 + 0.14 * h2(floor(p * 90.0));
#endif
}

// Red earth: terracotta-coloured, dusty, with darker patches and small pits.
void red_earth_top(vec2 p, out vec3 c, out float h) {
	float m = fbm(p * 1.6 + 3.0);
	c = mix(lin(vec3(0.5, 0.27, 0.17)), lin(vec3(0.68, 0.42, 0.28)), smoothstep(0.25, 0.75, fbm(p * 0.8)));
	c = mix(c, lin(vec3(0.38, 0.2, 0.13)), smoothstep(0.5, 0.75, m) * 0.6);
	c = mix(c, lin(vec3(0.74, 0.55, 0.4)), smoothstep(0.62, 0.8, fbm(p * 2.2 + 17.0)) * 0.5);   // dusty dry patches
	h = m * 0.004;
#ifndef LOW
	vec3 k = cells(p * 5.0 + 2.0);
	float pit = smoothstep(0.18, 0.08, k.x) * step(0.8, k.z);
	c *= 1.0 - 0.25 * pit;
	h -= pit * 0.004;
	vec3 k2 = cells(p * 22.0);
	float gr = smoothstep(0.5, 0.1, k2.x);
	c *= 0.82 + 0.28 * gr * k2.z + 0.08 * h2(floor(p * 80.0));
	h += gr * 0.002;
#endif
}
// ---- pale flagstones with lava in the cracks (30, Dec 22: the ash daylight map) ----
// (whole-number hashes: the same on every graphics card)
float fh(ivec2 i, int s) {
	uvec2 q = uvec2(i + ivec2(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ uint(s) * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float fn2(vec2 p, int s) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(fh(i, s), fh(i + ivec2(1, 0), s), f.x), mix(fh(i + ivec2(0, 1), s), fh(i + ivec2(1, 1), s), f.x), f.y);
}
// Stone or gap: the ONE place that says (the surface and its glow both ask). x: metres in from the stone's edge (below 0
// in the lava), y: the stone's own number, z, w: from its middle, metres. Thin cracks mostly; where it opens up they widen
// and whole stones are gone.
const float FLAG = 0.66;        // metres between the stones' middles (first guesses, all of these)
const float FLAG_GAP = 0.011;   // half a crack
// (wide: how far the ground has opened up there, 0..1)
vec4 flags_at(vec2 p, out float wide) {
	vec2 q = p / FLAG + (vec2(fn2(p * 2.3, 3), fn2(p * 2.3, 4)) - 0.5) * 0.14;
	ivec2 i = ivec2(floor(q));
	vec2 f = q - vec2(i);
	vec2 o[9];
	int n = 0;
	int best = 0;
	float d1 = 9.0;
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		ivec2 g = ivec2(x, y);
		o[n] = vec2(g) + vec2(fh(i + g, 1), fh(i + g, 2)) * 0.76 + 0.12 - f;
		float d = dot(o[n], o[n]);
		if (d < d1) { d1 = d; best = n; }
		n++;
	}
	float e = 9.0;
	for (int k = 0; k < 9; k++) {
		if (k != best) { e = min(e, dot(0.5 * (o[k] + o[best]), normalize(o[k] - o[best]))); }
	}
	ivec2 id = i + ivec2(best % 3 - 1, best / 3 - 1);
	float own = fh(id, 5);
	vec2 mid = (vec2(id) + 0.5) * FLAG;
	float opens = smoothstep(0.47, 0.68, fn2(mid * 0.42, 6) * 0.66 + fn2(mid * 1.15, 7) * 0.34);
	wide = opens;
	float gap = FLAG_GAP + 0.012 * own + opens * (0.02 + 0.09 * fh(id, 8));
	float d = e * FLAG - gap + (fn2(p * 13.0, 9) - 0.5) * 0.016;
	if (opens > 0.72 && fh(id, 10) < opens * 0.62) { d = -0.12 - e * FLAG * 0.3; }
	return vec4(d, own, -o[best] * FLAG);
}
void flags_top(vec2 p, out vec3 c, out float h) {
	float wide;
	vec4 s = flags_at(p, wide);
	float px = max(pxm, 0.0005);
	float on_it = smoothstep(-px * 0.5, max(px * 0.5, 0.003), s.x);
	float n = fn2(p * 4.0, 11);
	float fine = mix(fn2(p * 55.0, 12), 0.5, smoothstep(0.005, 0.02, px));
	c = mix(lin(vec3(0.735, 0.67, 0.6)), lin(vec3(0.655, 0.61, 0.57)), fract(s.y * 7.3)) * (0.78 + 0.26 * fract(s.y * 3.7));
	c *= 0.9 + 0.14 * n + 0.08 * fine;
	// scorched rims, uneven, darkest at the lip; a paler worn arris just inside
	float rim = s.x + (n - 0.5) * 0.03;
	c = mix(lin(vec3(0.17, 0.115, 0.095)), c, smoothstep(-0.004, 0.034, rim) * 0.75 + 0.25 * smoothstep(0.02, 0.1, rim));
	float bev = smoothstep(0.0, 0.03, s.x);
	h = on_it * (0.008 + 0.008 * bev + 0.0012 * fine);
	// a crack across some of them
	if (s.y > 0.42) {
		float a = s.y * 41.0;
		vec2 dir = vec2(cos(a), sin(a));
		float off = dot(s.zw, dir) + (fn2(p * 6.0, 13) - 0.5) * 0.12 + (fn2(p * 19.0, 14) - 0.5) * 0.03;
		float cr = (1.0 - smoothstep(0.002, 0.004 + px, abs(off))) * clamp(0.005 / px, 0.0, 1.0) * smoothstep(-0.05, 0.12, dot(s.zw, vec2(-dir.y, dir.x)) + 0.1);
		c *= 1.0 - 0.6 * cr;
		h -= cr * 0.003;
	}
	c = mix(mix(lin(vec3(0.15, 0.1, 0.085)), lin(vec3(0.32, 0.1, 0.05)), smoothstep(0.1, 0.4, wide)), c, on_it);
}
// Molten lava, the same wherever it shows (between the flagstones and in a pool beside them, so the two join): clear
// orange, slow darker swirls, a few small plates of cooled crust. rgb: its glow; a: 1 on a plate.
vec4 molten(vec2 p) {
	float t = TIME * 0.02;
	vec2 w = vec2(fn2(p * 0.9 + vec2(t, 0.0), 15), fn2(p * 0.9 - vec2(0.0, t * 1.2), 16)) - 0.5;
	float n = fn2(p * 1.5 + w * 2.6 + vec2(t, 0.0), 18);
	float m = fn2(p * vec2(4.6, 3.8) + w * 4.0 - vec2(0.0, t), 19);
	float v = n * 0.62 + m * 0.38;
	vec3 hot = mix(lin(vec3(0.965, 0.315, 0.13)), lin(vec3(1.0, 0.415, 0.16)), smoothstep(0.5, 0.8, v));
	float swirl = (1.0 - smoothstep(0.02, 0.085, abs(n - 0.4 + (m - 0.5) * 0.16))) * smoothstep(0.35, 0.65, fn2(p * 0.8 + 5.0, 20));
	hot = mix(hot, lin(vec3(0.706, 0.27, 0.122)), swirl * 0.75);
	// (the plates: small, angular, drifting along in a few places)
	vec2 q = p * 3.1 + w * 1.8;
	ivec2 i = ivec2(floor(q));
	vec2 f = q - vec2(i) - 0.5 - (vec2(fh(i, 21), fh(i, 22)) - 0.5) * 0.3;
	float a = fh(i, 23) * 3.1416;
	f = vec2(cos(a) * f.x + sin(a) * f.y, cos(a) * f.y - sin(a) * f.x);
	float r = max(max(abs(f.x), abs(f.y) * 1.5), abs(f.x + f.y) * 0.85) + (m - 0.5) * 0.12;
	float size = 0.07 + 0.27 * fh(i, 24) * fh(i, 27);
	float here = step(0.66, fh(i, 25)) * step(0.56, fn2(vec2(i) * 0.22, 26));
	float px = max(pxm, 0.0005) * 3.1;
	float plate = here * (1.0 - smoothstep(size - px, size + px, r));
	hot = mix(hot, lin(vec3(0.62, 0.2, 0.09)), here * (1.0 - smoothstep(size, size + 0.1 + px, r)) * 0.7);
	return vec4(hot * (1.0 - plate) * 1.4, plate);   // (1.4: as the film curve wants it to come out orange)
}
void pool_top(vec2 p, out vec3 c, out float h) {
	float plate = molten(p).a;
	c = mix(lin(vec3(0.3, 0.1, 0.05)), lin(vec3(0.22, 0.18, 0.17)) * (0.8 + 0.4 * fn2(p * 21.0, 23)), plate);
	h = plate * 0.006;
}
// the lava between the stones: bright where the ground has opened, elsewhere a dull ember deep in a scorched crack
vec3 flags_glow(vec2 p) {
	float wide;
	vec4 s = flags_at(p, wide);
	float px = max(pxm, 0.0005);
	float gap = 1.0 - smoothstep(-px * 0.5, max(px * 0.5, 0.003), s.x);
	vec3 ember = lin(vec3(0.6, 0.2, 0.09)) * (0.08 + 0.6 * smoothstep(0.4, 0.75, fn2(p * 2.6, 24)));
	vec3 hot = mix(ember, molten(p).rgb, smoothstep(0.12, 0.42, wide));
	return hot * gap * (0.72 + 0.28 * smoothstep(0.0, -0.03, s.x));
}

// where it glows (emission), for the hell kinds: coals in the ash, the lava's seams, a vent's heat
vec3 hell_glow(vec2 p) {
	float beat = 0.8 + 0.2 * sin(TIME * 1.3 + p.x * 0.7 + p.y * 0.5);
	if (kind == 18 || kind == 21) {
		vec3 k = cells(p * (kind == 18 ? 6.0 : 14.0));
		float coal = smoothstep(0.2, 0.05, k.x) * step(0.93, fract(k.z * 13.7));
		return vec3(1.0, 0.28, 0.04) * coal * 1.6 * beat;
	}
#ifdef SOFT
	if (kind == 19) {
		vec3 k = cells(p * 1.4 + vec2(fbm(p * 0.8), fbm(p * 0.8 + 3.0)) * 0.4);
		float d = k.y / 1.4;
		float seam = 1.0 - smoothstep(0.012, 0.05, d);
		float flow = 0.7 + 0.3 * sin(TIME * 0.9 + p.x * 2.0 - p.y * 1.3 + fbm(p * 3.0) * 4.0);
		return mix(vec3(1.0, 0.2, 0.02), vec3(1.0, 0.65, 0.15), seam * seam) * seam * 2.4 * flow;
	}
	if (kind == 20) {
		float vent = smoothstep(0.8, 0.88, fbm(p * 0.9 + 7.0));
		return vec3(1.0, 0.5, 0.05) * vent * 0.6 * beat;
	}
#endif
#ifdef LAVA
	if (kind == 30) { return flags_glow(p); }
	if (kind == 31) { return molten(p).rgb; }
#endif
	return vec3(0.0);
}

void top_mat_k(int k, float gr, vec2 p, float ac, out vec3 c, out float h) {   // (gr: a grass surface's `grow`)
	if (k < 0) { c = vec3(0.0); h = 0.0; }
#ifdef SOFT
	else if (k == 0) grass_grow_top(gr, p, c, h);
	else if (k == 1) soil_top(p, ac, c, h, true);
	else if (k == 2) gravel_top(p, c, h);
	else if (k == 5) sand_top(p, c, h);
	else if (k == 18) cinder_top(p, c, h);
	else if (k == 19) lava_top(p, c, h);
	else if (k == 20) brimstone_top(p, c, h);
	else if (k >= 22 && k <= 24) earth_top(p, k == 23 ? 1.0 : 0.25, k == 24 ? 0.6 : 0.0, c, h);   // (one call: each is all of it once more for the driver)
	else if (k == 25) grave_earth_top(p, c, h);
	else if (k == 27) red_earth_top(p, c, h);
	else if (k == 32) chips_top(p, c, h);
#endif
#ifdef BED
	else if (k == 3) mulch_top(p, c, h);
	else if (k == 4) bed_top(p, c, h);
	else if (k == 17) { soil_top(p, ac, c, h, false); c *= 0.78; }   // freshly dug: darker, damp, all clods
	else if (k == 21) hellbed_top(p, c, h);
	else if (k == 26) stones_path_top(p, c, h);
#endif
#ifdef LOT
	else if ((k >= 6 && k <= 8) || k == 16) parking_top(c, h);
#endif
#ifdef SLAB
	else if (k == 9 || k == 10) plain_top(p, c, h);
	else if (k == 15) sidewalk_top(c, h);
#endif
#ifdef PAVED
	else if (k == 11) flag_top(p, c, h);
	else if (k == 12) crazy_top(p, c, h);
	else if (k == 13) cobble_top(p, c, h);
	else if (k == 14) pavers_top(p, c, h);
#endif
#ifdef TILED
	else if (k == 28 || k == 29) tile_top(k, c, h);
#endif
#ifdef LAVA
	else if (k == 30) flags_top(p, c, h);
	else if (k == 31) pool_top(p, c, h);
#endif
#ifdef HOLY
	else if (k == 33) { c = lin(vec3(0.72, 0.88, 0.93)); h = 0.0; }   // (holy_water.gd draws it)
#endif
}

// ---- the land's own surface (terrain.gd draws it with this; a ground block blends into it) ----
// a soft cloud top, pale with a gold sheen in its folds
void cloud_top(vec2 p, out vec3 c, out float h) {
	float f = fbm(p * 0.6);
	float g = fbm(p * 2.3 + 4.0);
	c = mix(lin(vec3(0.9, 0.86, 0.8)), lin(vec3(1.0, 0.98, 0.93)), f);
	c = mix(c, lin(vec3(1.0, 0.84, 0.5)), smoothstep(0.55, 0.8, g) * 0.6);   // (warm gold in the folds: not snow)
	h = f * 0.04 + g * 0.01;
}

void rock_top(vec2 p, out vec3 c, out float h) {
	float f = fbm(p * 1.3);
	vec3 cr = cells(p * 2.2);
	c = lin(vec3(0.47, 0.46, 0.44)) * (0.75 + 0.45 * f) * (0.85 + 0.3 * cr.z);
	h = f * 0.03 + smoothstep(0.0, 0.08, cr.y) * 0.02;
}

// ---- an autumn meadow (Dec 23, the map Restless Acre): straw and olive, and leaves lying on it in drifts ----
// One leaf in most squares of a grid `size` m wide, turned any way, pointed at both ends with a wavy rim and a pale rib; it stays inside its
// square, so no neighbors need asking. Each row of squares is slid along by its own amount and the grid lies at an angle (`turn`), or the
// leaves would lie in lines. Returns how much of it covers this point.
float leaf_lying(vec2 p, mat2 turn, float size, float seed, float px, out vec3 lc) {
	vec2 g = turn * p / size + seed;
	float slide = h2(vec2(floor(g.y) * 1.3, seed + 3.3)) * 5.0;
	g.x += slide;
	vec2 i = floor(g);
	float lots = 0.1 + 0.75 * smoothstep(0.34, 0.8, n2(((i + 0.5 - vec2(slide, 0.0) - seed) * size) * turn * 0.3 + 50.0));   // (more of them in the drifts)
	float r1 = h2(i + seed);
	float r2 = h2(i + seed + 17.3);
	float r3 = h2(i * 1.7 + seed + 5.1);
	lc = r2 < 0.3 ? lin(vec3(0.6, 0.23, 0.09)) : r2 < 0.55 ? lin(vec3(0.84, 0.43, 0.12)) : r2 < 0.78 ? lin(vec3(0.84, 0.6, 0.2)) : lin(vec3(0.42, 0.26, 0.14));
	lc *= 0.75 + 0.5 * r1;
	if (r3 > lots) { return 0.0; }
	vec2 f = g - i - 0.5 - (vec2(r1, r2) - 0.5) * 0.36;
	float a = r3 / max(lots, 0.01) * 6.283;
	f = vec2(cos(a) * f.x + sin(a) * f.y, cos(a) * f.y - sin(a) * f.x);
	float u = f.x / 0.31;
	float w = 0.17 * (1.0 - u * u) * (1.0 + 0.3 * u) * (0.8 + 0.2 * abs(sin(u * 5.5 + r1)));
	float soft = 0.012 + px / size;
	lc *= 1.0 + 0.35 * (1.0 - smoothstep(0.004, 0.018 + soft * 0.5, abs(f.y)));
	return smoothstep(-soft * 0.5, soft * 0.5, w - abs(f.y)) * step(abs(u), 1.0);
}

void autumn_top(vec2 p, out vec3 c, out float h) {
	// (the meadow's blades and its lighter patches, grass_top(), without its clover and flowers: they'd be painted over)
	float bl = h2(floor(p * 55.0)) * 0.5 + h2(floor(p * 23.0 + 0.5)) * 0.3 + n2(p * 9.0) * 0.2;
	h = bl * 0.004;
	float l = mix(0.095, 0.2, smoothstep(0.25, 0.77, n2(p * 0.45))) * (0.8 + 0.38 * bl);
	float dry = smoothstep(0.3, 0.68, fbm(p * 0.22 + 31.0));
	c = mix(lin(vec3(0.43, 0.36, 0.18)), lin(vec3(0.63, 0.45, 0.22)), dry) * (0.5 + 3.4 * l);
	c = mix(c, lin(vec3(0.27, 0.2, 0.13)), smoothstep(0.62, 0.8, fbm(p * 0.5 + 77.0)) * 0.6);     // damp, bare places
	float px = px_m(p);
	float near = 1.0 - smoothstep(0.02, 0.05, px);        // (further off than that: their own average)
	float lots = 0.1 + 0.75 * smoothstep(0.4, 0.72, fbm(p * 0.3 + 50.0));
	c = mix(c, lin(vec3(0.62, 0.36, 0.14)), lots * 0.42 * (1.0 - near));
	if (near > 0.0) {
		vec2 at = p + (vec2(n2(p * 1.1), n2(p * 1.1 + 40.0)) - 0.5) * 0.3;
		for (int k = 0; k < 3; k++) {
			mat2 turn = k == 0 ? mat2(vec2(0.825, 0.565), vec2(-0.565, 0.825)) : k == 1 ? mat2(vec2(-0.416, 0.909), vec2(-0.909, -0.416)) : mat2(vec2(-0.936, -0.351), vec2(0.351, -0.936));
			vec3 lc;
			float m = leaf_lying(at, turn, k == 0 ? 0.24 : k == 1 ? 0.19 : 0.21, float(k) * 31.0, px, lc);
			c = mix(c, lc, m * near);
			h += m * near * 0.006;
		}
	}
}

// biome b (terrain.gd _BIOME_ID), the water's level, at p, height y, slope s0 (1 - the normal's y); em: its glow
void land_top(int b, float wat, vec2 p, float y, float s0, out vec3 c, out float h, out vec3 em) {
	float s = s0 + (n2(p * 0.7) - 0.5) * 0.06;     // (a ragged line where one surface gives way to the next)
	float wob = (fbm(p * 0.35) - 0.5) * 0.6;
	vec3 c2; float h2v;
	em = vec3(0.0);
	if (b == 0 || b == 6 || b == 7 || b == 8) {        // meadow, lakeside, river, autumn meadow
		if (b == 8) { autumn_top(p, c, h); } else { grass_top(p, c, h); }
		soil_top(p, p.x, c2, h2v, false);
		float bare = smoothstep(0.14, 0.24, s);
		c = mix(c, c2, bare); h = mix(h, h2v, bare);
		rock_top(p, c2, h2v);
		float rk = smoothstep(0.3, 0.4, s);
		c = mix(c, c2, rk); h = mix(h, h2v, rk);
		if (wat > -900.0) {
			sand_top(p, c2, h2v);
			float beach = 1.0 - smoothstep(wat + 0.12, wat + 0.32, y + wob * 0.15);
			c = mix(c, c2, beach); h = mix(h, h2v, beach);
			soil_top(p, p.x, c2, h2v, false);
			float under = 1.0 - smoothstep(wat - 0.25, wat - 0.05, y);
			c = mix(c, c2 * 0.7, under); h = mix(h, h2v, under);
		}
	} else if (b == 1) {                              // highlands
		grass_top(p, c, h);
		c *= vec3(0.85, 0.9, 0.7);
		rock_top(p, c2, h2v);
		float rk = max(smoothstep(0.2, 0.32, s), smoothstep(4.5, 6.0, y + wob * 2.0));
		c = mix(c, c2, rk); h = mix(h, h2v, rk);
		soil_top(p, p.x, c2, h2v, false);
		float bare = smoothstep(0.12, 0.2, s) * (1.0 - rk);
		c = mix(c, c2 * vec3(0.9, 0.85, 0.8), bare * 0.7); h = mix(h, h2v, bare * 0.7);
	} else if (b == 2) {                              // snowfield
		rock_top(p, c, h);
		float sn = 1.0 - smoothstep(0.3, 0.42, s + wob * 0.1);
		c = mix(c, lin(vec3(0.9, 0.93, 0.98)) * (0.92 + 0.1 * fbm(p * 3.0)), sn);
		h = mix(h, fbm(p * 1.5) * 0.02, sn);
	} else if (b == 3) {                              // dunes
		sand_top(p, c, h);
		c *= mix(vec3(1.0), vec3(1.08, 0.98, 0.86), smoothstep(0.0, 2.0, y));
		rock_top(p, c2, h2v);
		c2 *= vec3(1.15, 0.95, 0.75);
		float rk = smoothstep(0.32, 0.42, s);
		c = mix(c, c2, rk); h = mix(h, h2v, rk);
	} else if (b == 4) {                              // hell
		cinder_top(p, c, h);
		brimstone_top(p, c2, h2v);
		float br = smoothstep(0.6, 0.7, fbm(p * 0.18 + 7.0)) * (1.0 - smoothstep(0.2, 0.35, s));
		c = mix(c, c2, br); h = mix(h, h2v, br);
		lava_top(p, c2, h2v);
		float lv = smoothstep(0.66, 0.7, fbm(p * 0.09 + 3.0)) * (1.0 - smoothstep(0.06, 0.14, s));   // (pools on the flat)
		c = mix(c, c2, lv); h = mix(h, h2v, lv);
		em = lin(vec3(1.0, 0.35, 0.08)) * lv * smoothstep(0.55, 0.8, fbm(p * 1.7)) * 2.5;
	} else {                                          // heaven
		cloud_top(p, c, h);
	}
}

// ---- where ground meets ground (ground_mix.gd) ----
// the kinds that blend (keep in step with GroundMix.SOFT): grass, dirt, gravel, sand, cinders, lava cracks,
// brimstone, the earth floors, graveyard earth, red earth, bark chips
bool mix_soft(int k) { return k <= 2 || k == 5 || (k >= 18 && k <= 20) || (k >= 22 && k <= 25) || k == 27 || k == 32; }

vec4 mix_at(vec2 p) {
	ivec2 sz = textureSize(ground_mix, 0);
	ivec2 i = ivec2(floor((p - ground_mix_rect.xy) / ground_mix_rect.z));
	if (i.x < 0 || i.y < 0 || i.x >= sz.x || i.y >= sz.y - 1) { return vec4(0.0); }   // (the last row: colours)
	return texelFetch(ground_mix, i, 0);
}

// Near a border, which surface shows at p instead of this one: nk a block's kind (-1 the land, -2 none), nw how
// much of it, nt its colour. `own` is this surface's kind (-1: the land itself), `off` how far it stands over the
// land. ng: a grass one's `grow` (the map keeps it as a fraction of the kind's number: ground_mix.gd), and `gr` this
// surface's own, so moss meets a lawn in patches too. It looks across through a wandering offset (up to about three quarters of a metre), twice: where both
// land on the other side it's the other surface, where one does a scatter of it, so the line breaks up into
// interlocking patches that thin out into each other.
float mix_grow(float r) { return (r - 1.0) / 0.4; }

void ground_neighbour(vec2 p, int own, float gr, float off, out int nk, out float ng, out float nw, out vec3 nt) {
	ng = 0.0;
	nk = -2;
	nw = 0.0;
	nt = vec3(1.0);
	if (ground_mix_rect.w < 0.5) { return; }
	bool near = false;   // (the same all round, as nearly everywhere is: nothing to do, and no noise worked out)
	for (int y = -1; y <= 1 && !near; y++) {
		for (int x = -1; x <= 1 && !near; x++) {
			float r = mix_at(p + vec2(float(x), float(y)) * 0.95).r;
			near = int(r + 0.5) - 1 != own || (own == 0 && abs(mix_grow(r) - gr) > 0.1);
		}
	}
	if (!near) { return; }
	// (a broad sway, a middle one so the border isn't just a gentle wave along a straight join, and fine wobble;
	// never further than the look-around above reaches)
	vec2 wv = (vec2(fbm(p * 0.45 + vec2(3.1, 1.7)), fbm(p * 0.45 + vec2(8.7, 4.2))) - 0.5) * 3.0
			+ (vec2(fbm(p * 1.4 + vec2(1.3, 6.1)), fbm(p * 1.4 + vec2(5.9, 2.4))) - 0.5) * 1.8
			+ (vec2(n2(p * 3.1), n2(p * 3.1 + 5.0)) - 0.5) * 0.8;
	for (int s = 0; s < 2; s++) {
		vec2 jit = (vec2(n2(p * 7.1 + 2.0), n2(p * 7.1 + 9.0)) - 0.5) * 0.6;
		vec2 o = (s == 0 ? wv : wv * 0.45 + jit) * 0.65;
		float ol = length(o);
		vec4 m = mix_at(p + (ol > 0.9 ? o * (0.9 / ol) : o));
		int k = int(m.r + 0.5) - 1;
		bool hit = false;
		if (k == -1) {
			hit = own >= 0 && land_biome >= 0 && off < 0.45;
		} else if ((k != own || (k == 0 && abs(mix_grow(m.r) - gr) > 0.1)) && m.a > 0.5 && mix_soft(k)) {
			hit = abs(m.g - off) < (own < 0 ? 0.45 : 0.3);
		}
		if (hit && (nk == -2 || nk == k)) {
			if (nk == -2 && k >= 0) {
				nt = texelFetch(ground_mix, ivec2(int(m.b + 0.5), textureSize(ground_mix, 0).y - 1), 0).rgb;
			}
			if (nk == -2 && k == 0) { ng = mix_grow(m.r); }
			nk = k;
			nw += s == 0 ? 0.72 : 0.28;
		}
	}
	// (not a see-through film where they overlap: grit of the one scattered over the other, thinning out)
	if (nk != -2) {
		nw = smoothstep(0.36, 0.64, nw + (n2(p * 9.0 + 3.3) - 0.5) * 0.5 + (n2(p * 31.0 + 1.7) - 0.5) * 0.3);
	}
}

// ---- sides: layers going down from the top ----
// ---- Appearance (Sara, Dec 7: floor tiles can be weathered, clean, mossy, charred... and so can paving now) ----
// The same eight as a structure's look (Models.LOOK_NAMES); 0 "Weathered" is the surface as it was always drawn.
// Each is painted into the stone's own relief: what gathers in joints and pits does, what lies on the faces does.
// `cav` is how far down in a joint or pit a point is (1) rather than up on a stone's face (0), read off the
// height the kind's own top drew there (the AI pictures' height too).
float cavity(float h) {
	if (ai_tile > 0.0 && kind != 15) {
		float r = h / max(ai_depth, 0.0001);
		if (kind == 11) return 1.0 - smoothstep(0.38, 0.62, r);
		if (kind == 12) return 1.0 - smoothstep(0.42, 0.62, r);
		if (kind == 13) return 1.0 - smoothstep(0.12, 0.4, r);
		if (kind == 10) return (1.0 - smoothstep(0.47, 0.56, r)) * 0.8;
		return (1.0 - smoothstep(0.14, 0.27, r)) * 0.8;          // asphalt and the parking kinds: the pits
	}
	if (kind == 11 || kind == 12) return 1.0 - smoothstep(0.001, 0.0038, h);
	if (kind == 13) return 1.0 - smoothstep(0.002, 0.008, h);
	if (kind == 14) return 1.0 - smoothstep(0.0008, 0.0035, h);
	if (kind == 15) return 1.0 - smoothstep(-0.0026, 0.0003, h);
	if (kind == 26) return 1.0 - smoothstep(0.004, 0.013, h);
	if (kind == 30) return 1.0 - smoothstep(0.004, 0.012, h);
	if (kind == 28 || kind == 29) return 1.0 - smoothstep(TILE_FACE - 0.0008, TILE_FACE - 0.0001, h);
	return (1.0 - smoothstep(0.0, 0.0011, h)) * 0.7;
}
// About how high a stone's face stands (what ice and blood fill the joints up to).
float face_h() {
	if (ai_tile > 0.0 && kind != 15) { return ai_depth * 0.7; }
	return kind == 30 ? 0.014 : kind >= 28 ? TILE_FACE : kind == 13 ? 0.014 : kind == 26 ? 0.016 : (kind == 11 || kind == 12) ? 0.005 : kind == 14 ? 0.004 : 0.0015;
}
// How light the kind's stone is on average (Clean evens its stains out toward this).
float face_lum() {
	return kind == 13 ? 0.17 : kind == 14 ? 0.13 : kind == 26 ? 0.14 : (kind == 10 || kind == 15) ? 0.5 : (kind == 11 || kind == 12) ? 0.33 : 0.16;
}

// Splashes of blood: here and there a drop that landed hard, stretched the way it was flung, with a trail of smaller
// drops thrown on past it. 1 inside one.
float splats(vec2 p) {
	vec2 g = p * 2.0;                                   // one may start in each half-metre square
	vec2 i = floor(g);
	float best = 0.0;
	for (int y = -1; y <= 1; y++)
	for (int x = -1; x <= 1; x++) {
		vec2 cl = i + vec2(float(x), float(y));
		if (h2(cl + 5.1) < 0.4) { continue; }
		vec2 ctr = (cl + vec2(h2(cl + 1.7), h2(cl + 9.3)) * 0.8 + 0.1) / 2.0;
		if (fbm(ctr * 0.45 + 77.0) < 0.36) { continue; }   // (only near where it happened)
		float ang = h2(cl + 3.3) * 6.2832;
		vec2 dir = vec2(cos(ang), sin(ang));
		vec2 side = vec2(-dir.y, dir.x);
		float rad = 0.025 + 0.045 * h2(cl + 7.7);
		vec2 d = p - ctr;
		vec2 q = vec2(dot(d, dir) * 0.72, dot(d, side));
		float wob = (n2(d * 70.0 + cl * 3.0) - 0.5) * 0.45 * rad + (n2(d * 25.0 + cl) - 0.5) * 0.3 * rad;
		float m = 1.0 - smoothstep(rad * 0.88, rad, length(q) + wob);
		for (int s = 0; s < 6; s++) {
			float fs = float(s);
			float t = 1.5 + fs * 0.6 + h2(cl + fs * 2.1) * 0.7;          // how far out, in drop radii
			vec2 sp = ctr + (dir * t + side * (h2(cl + fs * 4.3) - 0.5) * 0.7 * t) * rad;
			float sr = rad * (0.34 - fs * 0.035) * (0.6 + 0.7 * h2(cl + fs * 6.1));
			vec2 e = p - sp;
			m = max(m, 1.0 - smoothstep(sr * 0.8, sr, length(vec2(dot(e, dir) * 0.55, dot(e, side)))));
		}
		best = max(best, m);
	}
	return best;
}

void wear_top(vec2 p, float cav, float top, inout vec3 c, inout float h, inout float rough, inout float spec) {
	vec3 c0 = c;
	float big = fbm(p * 0.33 + 3.1);
	float mid = fbm(p * 1.3 + 8.4);
	float fine = n2(p * 31.0);
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	bool tar = kind == 9 || (kind >= 6 && kind <= 8) || kind == 16;
	// (a parking lot's paint: Clean and Aged leave its colour alone)
	float paint = tar ? clamp(smoothstep(0.3, 0.5, lum) + smoothstep(0.12, 0.3, c.b - c.r), 0.0, 1.0) : 0.0;
	if (wear == 1) {                                    // Clean: newly laid
		if (tar) {
			c = c * 0.6 + lin(vec3(0.05, 0.05, 0.055)) * (0.85 + 0.3 * h2(floor(p * 140.0)));   // fresh black tarmac
			h *= 0.6;
		} else {
			float face = 1.0 - smoothstep(0.1, 0.5, cav);
			c *= mix(1.0, mix(lum, face_lum(), 0.5) / max(lum, 0.01), face);   // stains and grime evened out
			c = max(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.15), vec3(0.0)) * 1.08;   // colour fresh from the yard
			if (kind >= 28) {                           // tiles: just buffed (their stone's own colour is what it is)
				c = c0 * 1.04;
			} else if (kind == 26) {                           // stepping stones: fresh dark earth between them
				c = mix(c, lin(vec3(0.2, 0.15, 0.11)) * (0.85 + 0.25 * fine), smoothstep(0.3, 0.8, cav) * 0.8 * top);
			} else if (kind != 10 && kind != 15) {      // fresh pale mortar (sand between cobbles), not old dirt
				vec3 mortar = (kind == 13 || kind == 26) ? lin(vec3(0.62, 0.57, 0.48)) : lin(vec3(0.7, 0.68, 0.63));
				c = mix(c, mortar * (0.88 + 0.16 * fine), smoothstep(0.25, 0.75, cav) * 0.9 * top);
			}
		}
		c = mix(c, c0 * 1.06, paint);
		rough = kind >= 28 ? mix(0.13, 0.8, cav) : 0.8;
		spec = kind >= 28 ? 0.5 : 0.4;
	} else if (wear == 2) {                             // Mossy
		float damp = smoothstep(0.38, 0.72, big);
		// some joints full and spilling over the edges, some only dirt; cushions spreading over the damp faces
		float fill = smoothstep(0.35, 0.75, n2(p * 2.2 + 5.0) * 0.7 + damp * 0.5);
		float m = smoothstep(0.55 - 0.4 * fill, 0.8 - 0.35 * fill, cav) * smoothstep(0.0, 0.35, fill);
		m = max(m, smoothstep(0.62, 0.86, mid * 0.7 + damp * 0.4 + fine * 0.1));
		vec3 kc = cells(p * 38.0);                      // the cushions: little domes of moss, packed together
		float dome = smoothstep(0.75, 0.05, kc.x);
		m *= smoothstep(0.15, 0.5, n2(p * 21.0) * 0.5 + dome * 0.4 + m * 0.5);   // a ragged, tufted edge
		vec3 moss = mix(lin(vec3(0.17, 0.25, 0.07)), lin(vec3(0.32, 0.4, 0.12)), smoothstep(0.3, 0.75, fbm(p * 2.0 + 11.0)));
		moss = mix(moss, lin(vec3(0.42, 0.42, 0.16)), smoothstep(0.6, 0.85, n2(p * 6.0 + 3.0)) * 0.5);   // yellowing, drier
		moss *= 0.62 + 0.5 * dome;
		moss = mix(moss, lin(vec3(0.55, 0.6, 0.24)), step(0.975, h2(floor(p * 160.0))) * dome * 0.35);   // fruiting tips
		c *= 1.0 - 0.3 * damp * (1.0 - cav);            // damp, darker stone
		c *= mix(vec3(1.0), vec3(0.82, 0.9, 0.72), smoothstep(0.5, 0.8, big) * 0.5);   // a green film of algae
		// lichen crusts on the faces: irregular, grey-green, a paler rim; the odd orange one
		vec3 k = cells(p * 3.2 + 2.0 + vec2(n2(p * 9.0), n2(p * 9.0 + 4.0)) * 0.35);
		float r = 0.2 + 0.18 * fract(k.z * 7.0);
		float lich = step(0.74, k.z) * (1.0 - smoothstep(r * 0.75, r, k.x + (n2(p * 40.0) - 0.5) * 0.12)) * (1.0 - smoothstep(0.1, 0.35, cav));
		lich *= 0.55 + 0.45 * n2(p * 110.0);            // crusty, not painted on
		vec3 lc = k.z > 0.97 ? lin(vec3(0.74, 0.55, 0.22)) : mix(lin(vec3(0.5, 0.55, 0.42)), lin(vec3(0.7, 0.72, 0.6)), smoothstep(r * 0.5, r, k.x));
		c = mix(c, lc, lich * 0.6);
		c = mix(c, moss, m);
		h += m * (0.0015 + 0.003 * dome);
		rough = mix(rough, 1.0, m);
	} else if (wear == 3) {                             // Charred
		float scorch = smoothstep(0.25, 0.62, big * 0.75 + mid * 0.45);
		vec3 soot = lin(vec3(0.05, 0.045, 0.04)) * (0.75 + 0.5 * fine);
		c = mix(mix(c, vec3(lum), 0.45) * 0.42, soot, scorch * 0.92);   // smoke-dark everywhere, burnt black where hottest
		c = mix(c, soot, smoothstep(0.45, 0.75, fbm(p * 1.1 + 13.0)) * 0.6);   // smaller sooty smudges
		float rim = scorch * (1.0 - scorch) * 4.0;
		c = mix(c, lin(vec3(0.3, 0.17, 0.08)) * 0.55, rim * 0.3);   // a brown scorch round the burns
		c *= 0.88 + 0.24 * n2(p * 7.0) * n2(p * 19.0 + 3.0);   // soot laid on unevenly, in smudges
		// heat crazing: a few fine cracks across the hottest faces, wandering and dying out
		vec3 k = cells(p * 4.0 + vec2(fbm(p * 3.0), fbm(p * 3.0 + 5.0)) * 0.8);
		float face = 1.0 - smoothstep(0.1, 0.45, cav);
		float live = smoothstep(0.55, 0.68, fbm(p * 1.7 + 21.0)) * smoothstep(0.35, 0.6, n2(p * 6.0 + 2.0));
		float crz = (1.0 - smoothstep(0.0, 0.004 + 0.014 * live, k.y)) * smoothstep(0.5, 0.85, scorch) * face * live;
		c *= 1.0 - 0.7 * crz;
		h -= crz * 0.0012;
		// ash: grey, drifted into the joints and lying in soft heaps
		float ash = clamp(smoothstep(0.2, 0.65, cav) * (0.3 + 0.4 * scorch) + smoothstep(0.64, 0.82, fbm(p * 2.2 + 41.0)) * 0.6, 0.0, 1.0) * top;
		ash *= smoothstep(0.25, 0.6, n2(p * 60.0) + ash * 0.4);
		vec3 ashc = mix(lin(vec3(0.3, 0.29, 0.28)), lin(vec3(0.5, 0.49, 0.47)), n2(p * 90.0) * 0.6 + n2(p * 23.0) * 0.4);
		c = mix(c, ashc, ash * 0.65);
		h = mix(h, max(h, face_h() * 0.5), ash * 0.6);
		rough = 1.0;
		spec = mix(0.3, 0.12, scorch);
	} else if (wear == 4) {                             // Aged
		c = mix(c, vec3(lum) * vec3(1.08, 0.96, 0.8), 0.5);   // faded and yellowed with the years
		float lost = smoothstep(0.05, 0.5, cav) * top;  // the joints have lost their mortar: deeper, dark old soil
		c = mix(c, lin(vec3(0.2, 0.16, 0.12)) * (0.7 + 0.5 * fine), lost * 0.7);
		h -= lost * 0.002;
		float worn = smoothstep(0.0, 0.25, cav) * (1.0 - smoothstep(0.25, 0.6, cav));
		c *= 1.0 - 0.18 * worn;                         // edges worn round
		float st = smoothstep(0.58, 0.8, fbm(p * 0.7 + 31.0));
		c *= mix(vec3(1.0), vec3(0.78, 0.62, 0.45), st * 0.7);   // old tea-brown and rust stains
		vec3 k = cells(p * 16.0 + 3.0);
		float pit = step(0.7, k.z) * (1.0 - smoothstep(0.08, 0.16, k.x)) * (1.0 - cav);
		c *= 1.0 - 0.35 * pit;
		h -= pit * 0.0012;
		float weed = step(0.84, n2(p * 9.0)) * smoothstep(0.45, 0.8, cav) * smoothstep(0.3, 0.7, n2(p * 70.0)) * top;
		c = mix(c, mix(lin(vec3(0.2, 0.32, 0.1)), lin(vec3(0.42, 0.5, 0.18)), fine), weed);   // weeds in the cracks
		h += weed * 0.004;
		c = mix(c, mix(c0, vec3(dot(c0, vec3(0.3, 0.59, 0.11))) * vec3(1.05, 0.98, 0.85), 0.4) * 0.9, paint);
		rough = 1.0;
	} else if (wear == 5) {                             // Shadowy
		vec2 w = vec2(fbm(p * 0.9), fbm(p * 0.9 + 5.2)) * 1.6;
		float shade = smoothstep(0.42, 0.72, fbm(p * 0.45 + w));   // creeping tendrils of gloom
		c = mix(c, vec3(lum), 0.45) * vec3(0.52, 0.48, 0.62);       // drained, cold and dim
		c *= 1.0 - 0.6 * shade;
		c = mix(c, lin(vec3(0.03, 0.02, 0.05)), smoothstep(0.1, 0.6, cav) * (0.6 + 0.35 * shade) * top);   // black joints
		float edge = shade * (1.0 - shade) * 4.0;
		c += lin(vec3(0.16, 0.1, 0.24)) * edge * 0.1;   // a faint violet where the dark gives way
		rough = mix(rough, 0.5, shade * 0.7);           // dank: a dull sheen where the dark lies thickest
		spec = 0.35;
	} else if (wear == 6) {                             // Icy
		float sheet = smoothstep(0.56, 0.7, big + fine * 0.04) * top;
		float ice = clamp(max(smoothstep(0.2, 0.7, cav) * top, sheet), 0.0, 1.0);
		vec3 icec = mix(c * 0.5, lin(vec3(0.55, 0.68, 0.82)), 0.32);   // clear and dark: the stone shows through, blue
		vec3 kb = cells(p * 11.0 + 1.0);                // trapped bubbles and white flaws in it
		icec = mix(icec, lin(vec3(0.82, 0.88, 0.95)), (1.0 - smoothstep(0.05, 0.1, kb.x)) * step(0.8, kb.z) * 0.55);
		icec += lin(vec3(0.8, 0.88, 0.96)) * smoothstep(0.012, 0.0, kb.y) * step(0.55, n2(p * 3.0 + 8.0)) * 0.25;   // fracture lines
		// rime: a granular white crust, heaviest round the stones' edges and in the colder patches, built of
		// little plate crystals (the cell edges catch the light), none under the ice
		float edgef = smoothstep(0.0, 0.3, cav) * (1.0 - smoothstep(0.3, 0.7, cav));
		float grain = n2(p * 95.0) * 0.55 + n2(p * 210.0) * 0.45;
		float frost = clamp(smoothstep(0.32, 0.72, mid + edgef * 0.5) * 0.85 + 0.18, 0.0, 1.0) * smoothstep(0.05, 0.75, grain + 0.15);
		frost *= 1.0 - ice;
		vec3 kp = cells(p * 26.0 + 4.0);
		float plate = smoothstep(0.06, 0.0, kp.y) * frost;
		c = mix(c * vec3(0.8, 0.88, 0.98), lin(vec3(0.84, 0.88, 0.94)) * (0.86 + 0.18 * grain), frost * 0.82);
		c += lin(vec3(0.95, 0.97, 1.0)) * plate * 0.18;
		c = mix(c, icec, ice * 0.9);
		c += vec3(step(0.996, h2(floor(p * 220.0))) * frost * smoothstep(0.5, 0.8, n2(p * 3.0)) * 0.7);   // a crystal catching the light
		h = mix(h + frost * grain * 0.0007, face_h() + (n2(p * 4.0) - 0.5) * 0.0006, ice);
		rough = mix(mix(rough, 0.72, frost), 0.05, ice);
		spec = mix(spec, 0.6, ice);
	} else if (wear == 7) {                             // Bloodstained
		float f = fbm(p * 0.45 + 77.0);
		float zone = smoothstep(0.4, 0.6, f);           // where it happened
		float near = smoothstep(0.26, 0.48, f);
		c *= mix(vec3(1.0), vec3(0.86, 0.68, 0.64), smoothstep(0.3, 0.7, fbm(p * 1.6 + 30.0)) * 0.45);   // old stains scrubbed pale
		float pool = smoothstep(0.25, 0.65, cav) * near * top;   // run into the joints and pooled there
		float soak = zone * (0.55 + 0.45 * fbm(p * 3.0 + 9.0));  // soaked into the stone
		// smears where something was dragged through it
		vec2 dir = vec2(0.8, 0.6);
		float al = dot(p, dir);
		float ac = dot(p, vec2(-dir.y, dir.x));
		float smear = smoothstep(0.55, 0.7, n2(vec2(al * 0.6, ac * 9.0))) * smoothstep(0.5, 0.66, fbm(p * 0.3 + 50.0))
				* (0.5 + 0.5 * n2(vec2(al * 25.0, ac * 2.0)));
		float wet = clamp(max(pool, splats(p) * top), 0.0, 1.0);
		c = mix(c, c * vec3(0.6, 0.16, 0.13), clamp(soak * 0.8 + smear * 0.85, 0.0, 1.0));
		vec3 blood = mix(lin(vec3(0.3, 0.06, 0.045)), lin(vec3(0.44, 0.02, 0.03)), smoothstep(0.4, 0.9, wet));
		c = mix(c, blood * (0.78 + 0.28 * fine), wet * 0.93);
		c *= 1.0 - 0.35 * wet * (1.0 - wet) * 4.0;      // a darker crust round each edge
		h = mix(h, h * 0.2, smoothstep(0.3, 1.0, wet));   // (lying flat: a raised pool or drop rim was a sharp step that the bump lit white)
		rough = mix(rough, 0.55, smoothstep(0.6, 1.0, wet));   // wet and sticky: a soft sheen, not a mirror
		spec = mix(spec, 0.32, smoothstep(0.6, 1.0, wet));
	}
}

void side_mat(vec2 s, out vec3 c, out float h) {      // s = (along the face, depth)
	float d = s.y + (fbm(vec2(s.x * 1.4, s.y * 2.0)) - 0.5) * 0.14;
#ifdef LAVA
	if (kind == 31) {                // a crust, scorched black
		c = lin(vec3(0.15, 0.1, 0.085)) * (0.8 + 0.4 * n2(s * vec2(18.0, 30.0)));
		h = 0.0;
		return;
	}
	if (kind == 30) {                // pale flags over scorched black earth
		float sj = fh(ivec2(floor(vec2(s.x / 0.5, 0.0))), 17);
		c = mix(lin(vec3(0.42, 0.35, 0.31)) * (0.75 + 0.4 * sj), lin(vec3(0.12, 0.085, 0.075)), smoothstep(0.045, 0.065, d));
		c *= 0.85 + 0.25 * n2(s * vec2(18.0, 30.0));
		h = 0.0;
		return;
	}
#endif
#ifdef HOLY
	if (kind == 33) {
		c = lin(vec3(0.84, 0.82, 0.77));
		h = 0.0;
		return;
	}
#endif
#ifdef TILED
	if (kind == 28 || kind == 29) {   // a tile floor's edge: faced with the same stone, no joint but one under the top tile
		c = tile_stone(kind, s + vec2(5.3, 2.1), 1.0, px_m(s)) * 0.92;
		c *= 1.0 - 0.45 * (1.0 - smoothstep(0.0008, 0.0025, abs(s.y - 0.022)));
		h = 0.0;
		return;
	}
#endif
#ifdef SLAB
	if (kind == 10 || kind == 15) {  // concrete all the way down
		c = lin(vec3(0.72, 0.72, 0.7)) * (0.88 + 0.14 * h2(floor(s * 90.0)));
		h = 0.0;
		return;
	}
#endif
#ifdef PAVED
	if (kind >= 11 && kind <= 14) {   // the edge of the stones, over their bed of sand and gravel
		vec3 st = (kind == 14 ? lin(vec3(0.5, 0.27, 0.2)) : lin(vec3(0.5, 0.48, 0.45))) * (0.85 + 0.2 * h2(floor(s * 70.0)));
		vec3 bed = mix(lin(vec3(0.5, 0.44, 0.34)), lin(vec3(0.36, 0.33, 0.29)), h2(floor(s * 60.0)));
		c = mix(st, bed, smoothstep(0.06, 0.08, d));
		h = 0.0;
		return;
	}
#endif
	if (kind >= 6 && kind != 17 && kind < 18) {   // asphalt over a gravel base
		vec3 asph = lin(vec3(0.4, 0.43, 0.45)) * (0.85 + 0.25 * h2(floor(s * 120.0)));
		vec3 base = mix(lin(vec3(0.42, 0.4, 0.37)), lin(vec3(0.3, 0.28, 0.26)), h2(floor(s * 60.0)));
		c = mix(asph, base, smoothstep(0.07, 0.1, d));
		h = 0.0;
		return;
	}
	c = vec3(0.0);
	h = 0.0;
#if defined(SOFT) || defined(BED)
	if (kind >= 18 && kind <= 21) {   // hell: charred black earth in layers, a seam of ash, the odd ember
		c = mix(lin(vec3(0.09, 0.07, 0.07)), lin(vec3(0.2, 0.1, 0.07)), smoothstep(0.1, 0.5, d));
		c = mix(c, lin(vec3(0.32, 0.3, 0.29)), smoothstep(0.02, 0.0, abs(d - 0.22 - 0.05 * sin(s.x * 3.0))) * 0.7);
		c *= 0.85 + 0.25 * n2(s * vec2(18.0, 30.0));
		h = 0.0;
		return;
	}
	if (kind == 5) {
		c = mix(lin(vec3(0.84, 0.74, 0.52)), lin(vec3(0.72, 0.6, 0.4)), smoothstep(0.1, 0.7, d));
		c *= 0.97 + 0.03 * sin(d * 50.0 + n2(s * 3.0) * 3.0);
		c *= 0.9 + 0.18 * h2(floor(s * 140.0));
		h = 0.0;
		return;
	}
	vec3 top = lin(vec3(0.25, 0.17, 0.11));
	vec3 sub = lin(vec3(0.4, 0.28, 0.18));
	vec3 clay = lin(vec3(0.52, 0.4, 0.28));
	c = mix(top, sub, smoothstep(0.16, 0.32, d));
	c = mix(c, clay, smoothstep(0.65, 0.85, d));
	c = mix(c, lin(vec3(0.5, 0.36, 0.24)), smoothstep(1.4, 1.6, d) * (0.5 + 0.5 * sin(d * 6.0)));
	c *= 0.9 + 0.12 * sin(d * 38.0 + n2(s * vec2(2.0, 6.0)) * 4.0);   // thin bands
	c *= 0.85 + 0.28 * n2(s * vec2(18.0, 30.0));
	h = 0.0;
#ifndef LOW
	vec3 k = cells(s * 5.0);
	float rs = 0.16 + 0.14 * fract(k.z * 13.0);
	float stone = smoothstep(rs, rs - 0.05, k.x) * step(0.8, k.z) * smoothstep(0.08, 0.3, d);
	vec3 sc = mix(lin(vec3(0.45, 0.43, 0.41)), lin(vec3(0.58, 0.52, 0.44)), fract(k.z * 7.0));
	c = mix(c, sc * (0.7 + 0.5 * (rs - k.x) / rs), stone);
	h += stone * (rs - k.x) * 0.08;
	if (kind == 0 || kind == 4) {    // roots near the top
		float rt = abs(n2(vec2(s.x * 6.0, s.y * 2.0)) - 0.5);
		float root = smoothstep(0.03, 0.0, rt) * (1.0 - smoothstep(0.1, 0.3, d));
		c = mix(c, lin(vec3(0.55, 0.42, 0.3)), root * 0.8);
	}
#endif
#endif
}

void vertex() {
	bs = abs(UV2);   // (x below 0: a side following a round corner)
	arcl = vec2(UV.x, UV2.x < 0.0 ? 1.0 : 0.0);
	on = draped ? normalize(COLOR.rgb * 2.0 - 1.0) : NORMAL;
	own_off = draped ? COLOR.a * 3.0 - 0.5 : 0.0;
#ifndef LOW
	// (a soft block lying low on the land: its rounded shoulder pulled out square under a near-flat rim, so the land
	// meets a clean upright edge instead of crossing the curve at a long shallow angle, which showed as a line)
	if (draped && own_off < 0.1 && ground_mix_rect.w > 0.5 && mix_soft(kind)) {
		float hn = length(on.xz);
		if (hn > 0.01 && on.y > -0.5) {
			float b = clamp(min(bs.x, bs.y) * 0.035, 0.02, 0.07);
			VERTEX.xz += on.xz / hn * b * (1.0 - min(hn, 1.0));
		}
	}
#endif
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = transpose(mat3(MODEL_MATRIX)) * wp;
	op = VERTEX;
	dn = NORMAL;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ln = wn;
	if (draped) {
		// (drape.gd bent each normal n to (n.x - g.x n.y, n.y, n.z - g.y n.y) for the land's slope g: undo it)
		vec3 w0 = (MODEL_MATRIX * vec4(on, 0.0)).xyz;
		ln = vec3(0.0, 1.0, 0.0);
		if (w0.y > 0.2) {
			vec3 u = wn * (w0.y / max(wn.y, 0.001));
			vec2 g = (w0.xz - u.xz) / w0.y;
			ln = normalize(vec3(-g.x, 1.0, -g.y));
		}
	}
	across = UV2.x < 0.0 ? (bs.x >= bs.y ? VERTEX.z : VERTEX.x) : UV.x;
	dep = UV.y;
	own_off = draped ? own_off : wp.y;   // (on a flat map the floor is at 0)
}

void fragment() {
	pxm = max(length(dFdx(wp.xz)), length(dFdy(wp.xz)));
	float fray = 0.0;
	if (edge_w > 0.0) {
		float keep = (texture(edge_map, (op.xz - edge_lo) / edge_size).r - 0.5) * 0.5;
		if (keep < 0.2) {
			keep += ((n2(op.xz * 6.0) - 0.5) * 0.12 + (n2(op.xz * 17.0) - 0.5) * 0.05) * jag;   // (finer jags)
			if (keep < 0.0) {
				// crumbs and grit of it scattered past the ragged line
				vec3 cr = cells(op.xz * 9.0);
				if (jag < 0.5 || keep < -0.22 || cr.z < 0.3 || cr.x > 0.1 + 0.7 * (0.22 + keep)) { discard; }
				fray = 1.0;
			} else {
				fray = (1.0 - smoothstep(0.0, 0.06, keep)) * (0.35 + 0.65 * jag);
			}
		}
	}
	float up = on.y;
	vec3 col;
	float h;
	float rough = kind == 2 ? 0.85 : 0.95;
	float spec = 0.3;
	float nw = 0.0;       // how much a neighbouring surface shows here (ground_mix.gd), with its own colour
	vec3 ntint = tint;
	// A soft block lying low on the land (bent over it, its top within 10 cm): its few centimetres of edge are drawn
	// as its top and lit flat, so the outline doesn't show as a line where its ground carries on onto the land.
	bool low = false;
#if !defined(LOW) && defined(SOFT)
	low = draped && own_off < 0.1 && ground_mix_rect.w > 0.5 && mix_soft(kind);
#endif
	if (up < -0.5) {                       // underneath
		col = lin(vec3(0.3, 0.2, 0.13));
		h = 0.0;
	} else {
		float along = (abs(on.x) > abs(on.z) + 0.002 ? op.z : op.x) + wp.x + wp.z - op.x - op.z;
		if (arcl.y > 0.5) { along = arcl.x + MODEL_MATRIX[3].x + MODEL_MATRIX[3].z; }
		// how far the top layer lips over the edge
		float lip = kind == 32 ? 0.13 : kind == 0 ? 0.05 : kind == 2 ? 0.1 : kind == 3 ? 0.08 : kind == 4 ? 0.05 : (kind >= 5 && kind < 22) || kind == 26 || kind >= 28 ? 0.0 : 0.03;
		lip += (n2(vec2(along * 7.0, 0.0)) - 0.5) * lip * 0.7;
		if (kind == 0 && grow > -0.7) { lip += smoothstep(0.75, 1.0, n2(vec2(along * 19.0, 3.0))) * 0.05; }   // grass hanging down
		float on_top = smoothstep(0.5, 0.8, up);
		float lipw = 1.0 - smoothstep(lip - 0.006, lip + 0.006, dep);
		float tw = low ? 1.0 : max(on_top, lipw);
		vec3 tc = vec3(0.0); float th = 0.0;
		vec3 sc = vec3(0.0); float sh = 0.0;
		vec2 gp = up > 0.5 || low ? wp.xz : vec2(along, wp.y);
		vec3 nem = vec3(0.0);
		// The surface patterns painted here, each through the ONE call of top_mat_k below: this ground's own top
		// (a bent block's from up to three sides) and a neighbouring surface blending in. (Each call of it is the whole
		// switch over the ground kinds again for the graphics driver's compiler: the five there were made the first
		// frame with a ground block in it freeze for ~40 s whenever the pipeline cache didn't have it, Dec 17.)
		int sk[4] = int[4](0, 0, 0, 0);
		vec2 sp[4] = vec2[4](vec2(0.0), vec2(0.0), vec2(0.0), vec2(0.0));
		float sw[4] = float[4](0.0, 0.0, 0.0, 0.0);
		int n = 0;
		bool tri = false;
		float tot = 0.0;
		if (tw > 0.001) {
			if (draped && (up > 0.5 || low)) {
				// A bent block's top (drape.gd): the pattern laid from above, and from the sides where the land gets
				// steep, blended by how the surface faces, so stones, cracks and clods keep their true size on a slope.
				// gp: the main direction's coordinates (for the hell glow).
				bool paved = kind >= 11 && kind <= 14;
				vec3 q = paved ? lp : wp;
				vec3 w = pow(abs(low ? ln : (paved ? dn : wn)), vec3(8.0));
				w /= (w.x + w.y + w.z);
				float best = -1.0;
				tri = true;
				gp = q.xz;
				if (w.y > 0.02) { sk[n] = kind; sp[n] = q.xz; sw[n] = w.y; n++; tot += w.y; best = w.y; }
				if (w.x > 0.02) {
					vec2 s = vec2(q.z, q.y) + vec2(31.7, 0.0);
					sk[n] = kind; sp[n] = s; sw[n] = w.x; n++; tot += w.x;
					if (w.x > best) { best = w.x; gp = s; }
				}
				if (w.z > 0.02) {
					vec2 s = vec2(q.x, q.y) + vec2(0.0, 57.3);
					sk[n] = kind; sp[n] = s; sw[n] = w.z; n++; tot += w.z;
					if (w.z > best) { best = w.z; gp = s; }
				}
			} else {
				sk[0] = kind;
				sp[0] = up > 0.5 ? ((kind >= 11 && kind <= 14) ? lp.xz : wp.xz) : vec2(along, wp.y);
				sw[0] = 1.0;
				n = 1;
			}
		}
		int own = n;
		int nk = -2; float ng = 0.0; vec3 nt = vec3(1.0);
#if !defined(LOW) && defined(SOFT)
		// meeting another soft surface (or the land) at about this height: patches of it, blending in
		if ((up > 0.5 || low) && tw > 0.001 && ground_mix_rect.w > 0.5 && mix_soft(kind)) {
			// (it must be on the map here, or a texel away: not while Creative drags it somewhere new; and not a
			// piece set to keep a hard line)
			vec4 me = mix_at(wp.xz);
			bool mine = int(me.r + 0.5) - 1 == kind;
			for (int e = 0; e < 4 && !mine; e++) {
				vec2 d = vec2(e == 0 ? 1.0 : (e == 1 ? -1.0 : 0.0), e == 2 ? 1.0 : (e == 3 ? -1.0 : 0.0)) * ground_mix_rect.z;
				me = mix_at(wp.xz + d);
				mine = int(me.r + 0.5) - 1 == kind;
			}
			if (mine && me.a > 0.5) {
				ground_neighbour(wp.xz, kind, grow, own_off, nk, ng, nw, nt);
				if (nw > 0.0 && nk != -1) { sk[n] = nk; sp[n] = wp.xz; n++; }
			}
		}
#endif
		vec3 nc = vec3(0.0); float nh = 0.0;
		for (int i = 0; i < n; i++) {
			vec3 c1; float h1;
			top_mat_k(sk[i], i < own ? grow : ng, sp[i], across, c1, h1);
			if (i < own) {
				tc += c1 * sw[i]; th += h1 * sw[i];
			} else {
				nc = c1; nh = h1;
			}
		}
		if (tri) {
			tc /= max(tot, 0.0001);
			th /= max(tot, 0.0001);
		}
		if (kind == 28 || kind == 29) {   // polished stone, matt grout
			rough = tw > 0.5 ? mix(kind == 28 ? 0.24 : 0.3, 0.85, cavity(th)) : 0.4;
			spec = 0.5;
		}
		if (tw > 0.001) {
#ifdef WORN
			if (wear > 0) {
				bool face_up = up > 0.5 || low;
				wear_top(face_up ? wp.xz : vec2(along, wp.y), face_up ? cavity(th) : 0.15, face_up ? 1.0 : 0.0, tc, th, rough, spec);
			}
#endif
			if (up <= 0.5 && !low) { tc *= 0.8; }
		}
#if !defined(LOW) && defined(SOFT)
		if (nw > 0.0) {
			if (nk == -1) {
				land_top(land_biome, land_water, wp.xz, wp.y, draped ? 1.0 - ln.y : 0.0, nc, nh, nem);
				nt = vec3(1.0);
			}
			tc = mix(tc * tint, nc * nt, nw);   // (each with its own colour: the tint is put on here)
			th = mix(th, nh, nw);
			ntint = mix(tint, nt, nw);
			nem *= nw * tw;
		}
#endif
		if (tw < 0.999) {
			side_mat(vec2(along, dep), sc, sh);
#ifdef WORN
			if (wear > 0) {   // (the sides take its Appearance too, without what pools on top)
				float sr = rough; float ss = spec;
				wear_top(vec2(along, wp.y) + 13.0, 0.15, 0.0, sc, sh, sr, ss);
				if (tw < 0.5) { rough = sr; spec = ss; }
			}
#endif
		}
		col = mix(nw > 0.0 ? sc * tint : sc, tc, tw);
#if defined(SOFT) || defined(BED) || defined(LAVA)
		if (((kind >= 18 && kind <= 21) || kind == 30 || kind == 31) && tw > 0.5) {
			EMISSION = hell_glow(gp) * tw * (1.0 - nw);
		}
#endif
		EMISSION += nem;
		h = mix(sh, th, tw);
		// a thin dark line where the top layer meets the soil, and contact shading under it
		if (up <= 0.5 && !low) { col *= mix(0.6, 1.0, smoothstep(lip, lip + 0.05, dep)) * (1.0 - lipw * 0.0) + lipw * 0.0; }
	}
	// snow lies on top
	float sn = smoothstep(0.35, 0.75, (draped ? wn.y : up) + (n2(wp.xz * 2.5) - 0.5) * 0.35 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0);
	col = mix(col, vec3(0.85, 0.88, 0.95) * (nw > 0.0 ? ntint : vec3(1.0)), sn);
	col *= mix(1.0, 0.8, fray);   // (thin, broken stuff at a ragged edge: darker)
	ALBEDO = nw > 0.0 ? col : col * tint;
	ROUGHNESS = wear > 0 || (kind >= 28 && kind <= 31) ? mix(rough, 0.95, sn) : rough;
	SPECULAR = spec;
#ifndef LOW
	// bump from the painted height (screen-space surface gradient)
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 r1 = cross(dpdy, NORMAL);
	vec3 r2 = cross(NORMAL, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad * (1.0 - sn));
	if (low && up < 0.98) { NORMAL = normalize((VIEW_MATRIX * vec4(ln, 0.0)).xyz); }
	AO = clamp(0.55 + h * 30.0, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.3;
#endif
}
"""

# Shrubs and flower leaves: lumpy, leafy clumps, colour from the instance colour.
const PLANT_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform float lumpy = 0.2;
uniform float leafy = 1.0;
global uniform float snow_cover;
varying vec3 tint;
varying vec3 lp;
varying float upw;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 seed = MODEL_MATRIX[3].xyz * 0.0 + vec3(float(INSTANCE_ID) * 3.7);
	lp = VERTEX + seed;
	VERTEX += NORMAL * (n3(VERTEX * 3.2 + seed) - 0.5) * lumpy * 2.0;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xz += vec2(sin(TIME * 1.3 + w.x), cos(TIME * 1.1 + w.z)) * 0.012 * max(VERTEX.y, 0.0);
	upw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}
void fragment() {
	float l = n3(lp * 11.0);
	float l2 = n3(lp * 23.0 + 4.0);
	float clump = mix(1.0, 0.62 + 0.55 * smoothstep(0.25, 0.8, l) + 0.15 * l2, leafy);
	vec3 c = tint * clump * (0.8 + 0.3 * clamp(upw, 0.0, 1.0));
	c = mix(c, vec3(0.88, 0.9, 0.96), smoothstep(0.3, 0.8, upw) * clamp(snow_cover * 1.3, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	BACKLIGHT = c * 0.35;
}
"""

static var _shaders := {}        # what `part` says, and LOW -> Shader
static var _mats := {}           # kind|q -> ShaderMaterial
static var _meshes := {}         # size key -> ArrayMesh
static var _extras := {}         # kind|size|q -> Array of [Mesh/MultiMesh, Material, Transform3D or null]
static var _rock_mesh: ArrayMesh
static var _plant_mat: ShaderMaterial
static var _flower_mat: StandardMaterial3D
static var _stone_mat: StandardMaterial3D
static var _clod_mat: StandardMaterial3D
static var _wood_mat: StandardMaterial3D
static var _tuft_mat: ShaderMaterial


# A ground block of `size` (x width, y thickness, z depth), bottom-centre at the origin, top at y = size.y.
# `rough`: a border row gone to seed (ROUGHS). `bent`: run_bend.gd's sections, for an edging or border with a bend or cut
# ends (it runs along x, however short). `variant`: a tile floor's stone or a grass's place on its slider (_variant_of).
# `at`: where a row of books starts along its endless shelf (book_row.gd).
# `later`: it is for drape.gd, on a map with land: a privacy fence is only built there, not here and then again.
static func make(kind: String, size: Vector3, color := Color.WHITE, wear := 0, rough := false, bent := [], variant := -1, at := 0.0, later := false) -> Node3D:
	if not KINDS.has(kind):
		kind = "grass"
	size = fit(kind, Vector3(maxf(size.x, 0.1), maxf(size.y, 0.02), maxf(size.z, 0.1)))
	var q := _quality()
	_globals()
	var root := Node3D.new()
	root.name = "GroundBlock"
	if variant >= 0 and kind in GRASSES:   # (however it was called, it is the slider's now)
		kind = "grass"
		if variant == GrassGrowth.LAWN:
			variant = -1
	var gm := {"kind": kind, "size": size, "color": color}
	if variant >= 0 and kind == "grass":
		gm["grow"] = GrassGrowth.shade(variant)
	_mix().watch(root, gm)   # (where it meets other ground: ground_mix.gd)
	if kind in EDGINGS:
		return _make_edging(root, kind, size, color, rough and takes_rough(kind), bent if takes_bend(kind) else [], at, wear, variant, later)
	var mi := MeshInstance3D.new()
	mi.name = "Block"
	# (Sara, Nov 28: "The edges of the asphalt and parking lot pieces all seem to be slightly rounded. It makes it
	# so when two are butted up together you can see a seam. Please do not round the edges." Street surfaces and
	# paving are square-edged; a sidewalk keeps its tooled edge; the earthy blocks keep their rounded shoulder.)
	var bevel := _bevel(kind)
	mi.mesh = _box_mesh(size, bevel)
	if kind == "grave_mound":
		mi.mesh = _mound_mesh(size)
	elif bevel == 0.0:
		root.set_meta("box", [size, bevel])   # (its rounded shoulders square off where it butts against other ground)
	mi.material_override = _mat(kind, q, color, wear, variant)
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position.y = size.y / 2.0
	if kind == "grave_mound":   # (a heap, not a block: something you step over)
		shape.size = Vector3(size.x * 0.8, size.y * 0.55, size.z * 0.9)
		cs.position.y = size.y * 0.275
	body.add_child(cs)
	root.add_child(body)
	_add_parts(root, _get_extras(kind, size, q, variant, color))
	return root


static func _bevel(kind: String) -> float:
	return 0.0015 if (kind in STREET_KINDS or TILES.has(kind) or kind in ["lava_flags", "lava_pool", "holy_pool"]) and kind != "sidewalk" else (0.02 if kind == "sidewalk" else 0.0)


# ---- shaped blocks (Ted, Dec 2: "pull flooring into irregularly shaped pieces... with holes where other
# structures live", and "a transition, rather than a straight line" where two ground types meet) ----
# A ground piece may carry:
#   "cells": the block cut into squares, rows of '0' (no ground) and '1' joined by "/" (row = z, column = x,
#            from the block's -x,-z corner). Squares past the end of the grid are ground, so stretching or
#            resizing a block just adds ground.
#   "cell":  a square's size in metres (0.25 to 4).
#   "edge":  how far in (metres, up to 3) the edge breaks up: the top fades into ragged patches and loose
#            crumbs and slopes down to the floor, so a block laid over another one blends into it.
#   "smooth": (Ted, Dec 4: "you can still clearly see all the squares and straight lines") how far (metres, up
#            to 4) the outline is smoothed: the squares' staircase and corners, the block's own corners too,
#            are rounded off into curves, and anything thinner than about this is smoothed away. On its own the
#            line is clean; with "edge" it is ragged along the smoothed line.
# The squares follow the block's own x and z; only "smooth" bends the line off them.

const MAX_CELLS := 160000      # (400 x 400 squares)
const MAX_SMOOTH := 4.0
const _FINE := 0.25            # the ragged edge is worked out on a grid this fine (metres)
const _MAX_TEXELS := 250000
static var _shaped := {}       # key -> [mesh, collision rects (Rect2), texture, info]
static var _shaped_mats := {}
static var _keeps := {}        # key -> which extras stay (a Callable: not there when map_cache.gd put the shape back from disk)
static var _sieved := {}       # key and what the extras were made from -> the extras that stayed


static func from_piece(p: Dictionary, later := false) -> Node3D:
	var keys := KINDS.keys()
	var kind: String = keys[clampi(int(p.get("look", 0)), 0, keys.size() - 1)]
	var a: Array = p.get("size", [4.0, 0.3, 4.0])
	var size := Vector3(float(a[0]), float(a[1]), float(a[2]))
	var color := Color(str(p.get("color", "#ffffff")))
	var cells := str(p.get("cells", ""))
	var edge := clampf(float(p.get("edge", 0.0)), 0.0, 3.0)
	var smooth := clampf(float(p.get("smooth", 0.0)), 0.0, MAX_SMOOTH)
	var wear := clampi(int(p.get("wear", 0)), 0, WEAR_COUNT - 1) if takes_wear(kind) else 0
	var straight := straight_of(p)
	var variant := _variant_of(p, kind)
	var node: Node3D
	if (cells == "" and edge <= 0.0 and smooth <= 0.0) or kind in EDGINGS or kind == "grave_mound":
		var at := 0.0
		if kind == BOOKS:   # (where along the endless shelf it stands: book_row.gd)
			var r: Array = p.get("rot", [0, 0, 0])
			var pa: Array = p.get("pos", [0, 0, 0])
			at = BookRow.start_of(Vector3(float(pa[0]), float(pa[1]), float(pa[2])), Vector3(float(r[0]), float(r[1]), float(r[2])), fit(kind, size))
		node = make(kind, size, color, wear, p.get("rough", false) == true, RunBend.of(p) if takes_bend(kind) and RunBend.bends(p) else [], variant, at, later)
		if straight != 0 and not kind in EDGINGS and kind != "grave_mound":
			(node.get_meta("gmix", {}) as Dictionary)["straight"] = straight
		if Outline.on(p):
			Outline.put(node, kind, Outline.plan_of(p, size), _shoulder(size, _bevel(kind)))
	else:
		var plan = Outline.plan_of(p, size) if Outline.on(p) else null
		node = make_shaped(kind, size, color, cells, clampf(float(p.get("cell", 1.0)), 0.25, 4.0), edge, smooth, wear, straight, variant, plan)
		if plan != null:
			Outline.put(node, kind, plan, -1.0)
	if p.get("blend", true) == false:   # (a piece set to keep a hard line where it meets other ground)
		var info: Dictionary = node.get_meta("gmix", {})
		info["blend"] = false
	return node


# ---- edges kept straight (Ted, Dec 13: "sometimes, we want one, or more, edges of the ground to be straight and one
# or more that we want to blend into the adjacent ground texture") ----
# A ground piece's "straight" is a bit for each of its own sides (they turn with it) that keeps a clean, straight
# line: SIDE_N its -z side, SIDE_E +x, SIDE_S +z, SIDE_W -x. Left out (0), every side blends as before, so old maps
# look the same. A straight side: no ragged edge or smoothing along it (the block stands full height to it and
# ends in an upright face), and nothing blends across it either way (ground_mix.gd paints a band along it as
# hard ground). The other sides break up, smooth and blend as they always did. Holes painted in the middle keep
# their own edge.
const SIDE_N := 1
const SIDE_E := 2
const SIDE_S := 4
const SIDE_W := 8


static func straight_of(p: Dictionary) -> int:
	return clampi(int(p.get("straight", 0)), 0, 15)


# Is the square (cx, cz) ground? (Past the grid's end: yes.)
static func cell_filled(rows: PackedStringArray, cx: int, cz: int) -> bool:
	if cz < 0 or cz >= rows.size() or cx < 0 or cx >= rows[cz].length():
		return true
	return rows[cz][cx] != "0"


static func make_shaped(kind: String, size: Vector3, color: Color, cells: String, cell: float, edge: float, smooth := 0.0, wear := 0, straight := 0, variant := -1, plan = null) -> Node3D:
	if variant >= 0 and kind in GRASSES:
		kind = "grass"
		if variant == GrassGrowth.LAWN:
			variant = -1
	size = Vector3(maxf(size.x, 0.1), maxf(size.y, 0.02), maxf(size.z, 0.1))
	var q := _quality()
	_globals()
	var key := "%s|%.3f|%.3f|%.3f|%d|%d|%.3f|%.3f|%.3f|%d" % [kind, size.x, size.y, size.z, cells.hash(), cells.length(), cell, edge, smooth, straight]
	if plan != null and plan.rounded and (edge > 0.0 or smooth > 0.0):   # (the ragged or smoothed line follows round corners)
		key += "|" + plan.key
	else:
		plan = null
	if not _shaped.has(key):
		if _shaped.size() > 64:
			_shaped.clear()
			_shaped_mats.clear()
			_keeps.clear()
			_sieved.clear()
		_shape_up(key, kind, size, cells, cell, edge, smooth, straight, plan)
	var built: Array = _shaped[key]
	var root := Node3D.new()
	root.name = "GroundBlock"
	var gm := {"kind": kind, "size": size, "color": color, "cells": cells, "cell": cell}
	if straight != 0:
		gm["straight"] = straight
	if variant >= 0 and kind == "grass":
		gm["grow"] = GrassGrowth.shade(variant)
	_mix().watch(root, gm)
	var mi := MeshInstance3D.new()
	mi.name = "Block"
	mi.mesh = built[0]
	var mkey := "%s|%d|%s|%d|%d" % [key, 0 if q == 0 else 1, color.to_html(false), wear, variant]
	if not _shaped_mats.has(mkey):
		var m: ShaderMaterial = _mat(kind, q, color, wear, variant).duplicate()
		if built[2] != null:
			var info: Array = built[3]
			m.set_shader_parameter("edge_map", built[2])
			m.set_shader_parameter("edge_w", maxf(edge, 0.1))
			m.set_shader_parameter("jag", 1.0 if edge > 0.0 else 0.0)
			m.set_shader_parameter("edge_lo", info[0])
			m.set_shader_parameter("edge_size", info[1])
		_shaped_mats[mkey] = m
	mi.material_override = _shaped_mats[mkey]
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	for r in built[1]:
		var rect: Rect2 = r
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(rect.size.x, size.y, rect.size.y)
		cs.shape = shape
		cs.position = Vector3(rect.position.x + rect.size.x * 0.5, size.y * 0.5, rect.position.y + rect.size.y * 0.5)
		body.add_child(cs)
	root.add_child(body)
	# the small extras (tufts, stones, plants), kept off the holes and out of the ragged edge
	# (once for every copy of it, Dec 25: asking for each tuft's place was most of what a shaped piece took)
	var skey := "%s|%d|%d|%s" % [key, q, variant, color.to_html()]
	if not _sieved.has(skey):
		if not _keeps.has(key):
			_shape_up(key, kind, size, cells, cell, edge, smooth, straight, plan)
		var keep: Callable = _keeps[key]
		var parts := []
		for e in _get_extras(kind, size, q, variant, color):
			var item: Array = e
			if item[0] is MultiMesh:
				var src: MultiMesh = item[0]
				var xf := []
				var cols := []
				var at: Array[Transform3D] = load("res://scripts/multi_fill.gd").places(src)
				var tint: Array[Color] = load("res://scripts/multi_fill.gd").colors(src)
				for i in src.instance_count:
					if keep.call(at[i].origin):
						xf.append(at[i])
						cols.append(tint[i])
				if xf.size() > 0:
					parts.append([_multi(src.mesh, xf, cols), item[1], item[2]] + item.slice(3))
			elif keep.call((item[3] as Transform3D).origin):
				parts.append(item)
		_sieved[skey] = parts
	_add_parts(root, _sieved[skey])
	return root


static func _shape_up(key: String, kind: String, size: Vector3, cells: String, cell: float, edge: float, smooth: float, straight: int, plan) -> void:
	var made := _build_shaped(kind, size, cells, cell, edge, smooth, straight, plan)
	_keeps[key] = made.pop_at(2)
	if not _shaped.has(key):
		_shaped[key] = made


static func _build_shaped(kind: String, size: Vector3, cells: String, cell: float, edge: float, smooth := 0.0, straight := 0, plan = null) -> Array:
	var rows := cells.split("/") if cells != "" else PackedStringArray()
	# (sides kept straight: past them counts as more of the block, not bare ground)
	var keep_w := straight & SIDE_W != 0
	var keep_e := straight & SIDE_E != 0
	var keep_n := straight & SIDE_N != 0
	var keep_s := straight & SIDE_S != 0
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	# the working grid: squares of s metres, lined up with the cells
	var k := 1
	var soft := edge > 0.0 or smooth > 0.0   # (a line that isn't the squares': worked out on a finer grid)
	if soft:
		k = maxi(1, ceili(cell / _FINE - 0.001))
		while k > 1 and ceilf(size.x * k / cell) * ceilf(size.z * k / cell) > _MAX_TEXELS:
			k -= 1
	var s := cell / float(k)
	var nx := maxi(1, ceili(size.x / s - 0.001))
	var nz := maxi(1, ceili(size.z / s - 0.001))
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	for i in nx + 1:
		xs.append(minf(-hx + i * s, hx))
	for j in nz + 1:
		zs.append(minf(-hz + j * s, hz))
	var fill := PackedByteArray()
	fill.resize(nx * nz)
	for j in nz:
		for i in nx:
			fill[j * nx + i] = 1 if cell_filled(rows, i / k, j / k) else 0
	# round corners (ground_outline.gd): how far in from the curve each square's middle is, for the ragged or smoothed line. The
	# squares themselves stay; the finished mesh is cut along the curve.
	var curve: PackedFloat32Array = Outline.inwards(plan, xs, zs, straight, edge) if plan != null else PackedFloat32Array()
	# smoothing: blur the squares (twice over a box: near enough a bell curve; past the block is bare) and keep
	# what's more than half ground. `soft_v` is that blur, for a clean smooth line between the fine squares.
	var soft_v := PackedFloat32Array()
	var soft_g := 1.0
	if smooth > 0.0:
		var rb := maxi(1, roundi(smooth / s * 0.5))
		soft_v.resize(nx * nz)
		for at in fill.size():
			soft_v[at] = float(fill[at]) if curve.is_empty() else float(fill[at]) * clampf(0.5 + curve[at] / s, 0.0, 1.0)
		for pass_ in 2:
			soft_v = _box_blur(soft_v, nx, nz, rb, true, keep_w, keep_e)
			soft_v = _box_blur(soft_v, nx, nz, rb, false, keep_n, keep_s)
		for at in fill.size():
			fill[at] = 1 if soft_v[at] >= 0.5 else 0
		soft_g = 0.25 * float(2 * rb + 1)   # (so `keep` falls about 0.25 a fine square across the line)
	# how far each square's middle is from the nearest bare ground (squares; the block's outline counts)
	var d := PackedFloat32Array()
	d.resize(nx * nz)
	var far := nx + nz   # (a straight side is never the nearest bare ground)
	for j in nz:
		for i in nx:
			var to_out := mini(mini(far if keep_w else i, far if keep_e else nx - 1 - i), mini(far if keep_n else j, far if keep_s else nz - 1 - j))
			d[j * nx + i] = float(to_out) + 1.0 if fill[j * nx + i] else 0.0
	var r2 := 1.41421
	for j in nz:
		for i in nx:
			var at := j * nx + i
			if d[at] == 0.0:
				continue
			var v := d[at]
			if i > 0: v = minf(v, d[at - 1] + 1.0)
			if j > 0:
				v = minf(v, d[at - nx] + 1.0)
				if i > 0: v = minf(v, d[at - nx - 1] + r2)
				if i < nx - 1: v = minf(v, d[at - nx + 1] + r2)
			d[at] = v
	for j in range(nz - 1, -1, -1):
		for i in range(nx - 1, -1, -1):
			var at := j * nx + i
			if d[at] == 0.0:
				continue
			var v := d[at]
			if i < nx - 1: v = minf(v, d[at + 1] + 1.0)
			if j < nz - 1:
				v = minf(v, d[at + nx] + 1.0)
				if i < nx - 1: v = minf(v, d[at + nx + 1] + r2)
				if i > 0: v = minf(v, d[at + nx - 1] + r2)
			d[at] = v
	for at in d.size():
		d[at] = maxf(d[at] - 0.5, 0.0) * s if fill[at] else 0.0   # (metres from the middle to the edge)
	if not curve.is_empty():
		for at in d.size():
			d[at] = clampf(curve[at], 0.0, d[at])
	# where the ragged line runs: `keep` > 0 is solid ground, below 0 crumbs and then nothing. Worked out here,
	# not in the shader, so the block's shape (sloping down past the line) and its look agree.
	var keepg := PackedFloat32Array()
	keepg.resize(nx * nz)
	if edge <= 0.0 and smooth > 0.0:
		for at in fill.size():
			keepg[at] = clampf((soft_v[at] - 0.5) * soft_g, -1.0, 1.0)
	elif edge > 0.0:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.fractal_type = FastNoiseLite.FRACTAL_FBM
		fn.fractal_octaves = 3
		fn.seed = 7 + _KIND_ID[kind]
		fn.frequency = 0.55 / maxf(edge, 0.25)
		for j in nz:
			for i in nx:
				var at := j * nx + i
				var t := clampf(d[at] / edge, 0.0, 1.0)
				var n := clampf(fn.get_noise_2d(-hx + (i + 0.5) * s, -hz + (j + 0.5) * s) * 0.75 + 0.5, 0.0, 1.0)
				keepg[at] = t - (0.08 + n * 0.86) if fill[at] else -1.0
	var clean := smooth > 0.0 and edge <= 0.0   # (a smoothed line without the ragged edge)
	var top := size.y
	if soft:
		top += 0.004 + 0.0015 * float(_KIND_ID[kind] % 8)   # (sits a hair over a block it's laid on)
	# each corner's height: full in the middle, sloping down to the floor across the ragged edge
	# each corner's height: full on solid ground, dropping to the floor just past the ragged line (laid over
	# another block, the line shows sharp and the crumbs go under it; on the bare floor, they lie on it)
	var hv := PackedFloat32Array()
	hv.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			var h := top
			if soft:
				var lo := 1.0
				var avg := 0.0
				for o in [[-1, -1], [0, -1], [-1, 0], [0, 0]]:
					var ti: int = i + int(o[0])
					var tj: int = j + int(o[1])
					# (over a straight side: as the square inside it, so the block stands full height to its edge)
					if (ti < 0 and keep_w) or (ti >= nx and keep_e):
						ti = clampi(ti, 0, nx - 1)
					if (tj < 0 and keep_n) or (tj >= nz and keep_s):
						tj = clampi(tj, 0, nz - 1)
					var kv: float = keepg[tj * nx + ti] if ti >= 0 and tj >= 0 and ti < nx and tj < nz else -1.0
					lo = minf(lo, kv)
					avg += kv * 0.25
				if clean:
					# the corner's own place against the line: full height up to it, so a clean curve over another
					# block isn't cut back to the squares where the slope dips under that block
					var tc := clampf((avg + 0.3) / 0.18, 0.0, 1.0)
					h = maxf(top * tc * tc * (3.0 - 2.0 * tc), 0.006)
				elif lo < 0.0:
					var t := clampf((lo + 0.2) / 0.16, 0.0, 1.0)
					h = maxf(top * t * t * (3.0 - 2.0 * t), 0.006)
			hv[j * (nx + 1) + i] = h
	var long_x := size.x >= size.z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv2 := Vector2(size.x, size.z)
	# the flat middle: squares with all four corners at full height, merged into rectangles
	var flat := PackedByteArray()
	flat.resize(nx * nz)
	for j in nz:
		for i in nx:
			var c0 := j * (nx + 1) + i
			# (give or take a hundredth of a mm: hv is single precision, so a corner at full height read as just under
			# it and every square of a ragged block's middle was drawn on its own, not merged)
			var tf := top - 0.00001
			flat[j * nx + i] = 1 if fill[j * nx + i] and hv[c0] >= tf and hv[c0 + 1] >= tf and hv[c0 + nx + 1] >= tf and hv[c0 + nx + 2] >= tf else 0
	for r in _rects(flat, nx, nz):
		var ri: Rect2i = r
		var x0 := xs[ri.position.x]
		var x1 := xs[ri.end.x]
		var z0 := zs[ri.position.y]
		var z1 := zs[ri.end.y]
		_sq(st, [Vector3(x0, top, z0), Vector3(x1, top, z0), Vector3(x1, top, z1), Vector3(x0, top, z1)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [0.0, 0.0, 0.0, 0.0], long_x, uv2)
		if not soft:
			_sq(st, [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], [top, top, top, top], long_x, uv2)
	# the sloping, ragged edge: one square at a time
	if soft:
		var nrm := []
		nrm.resize((nx + 1) * (nz + 1))
		for j in nz + 1:
			for i in nx + 1:
				var at := j * (nx + 1) + i
				var hl := hv[at - 1] if i > 0 else hv[at]
				var hr := hv[at + 1] if i < nx else hv[at]
				var hb := hv[at - nx - 1] if j > 0 else hv[at]
				var hf := hv[at + nx + 1] if j < nz else hv[at]
				nrm[at] = Vector3(-(hr - hl) / (2.0 * s), 1.0, -(hf - hb) / (2.0 * s)).normalized()
		for j in nz:
			for i in nx:
				var fi := j * nx + i
				if flat[fi] or not (fill[fi] or (clean and keepg[fi] > -0.3)) or (not curve.is_empty() and curve[fi] < -s):
					continue   # (a clean smoothed line can run into the squares just outside: the shader cuts it)
				var c := [j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i]
				var pts := [Vector3(xs[i], hv[c[0]], zs[j]), Vector3(xs[i + 1], hv[c[1]], zs[j]), Vector3(xs[i + 1], hv[c[2]], zs[j + 1]), Vector3(xs[i], hv[c[3]], zs[j + 1])]
				_sq(st, pts, [nrm[c[0]], nrm[c[1]], nrm[c[2]], nrm[c[3]]], [0.0, 0.0, 0.0, 0.0], long_x, uv2)
		# a straight side ends in an upright face, square by square, as high as the top comes to it
		for side in [[keep_w, true, 0, Vector3.LEFT], [keep_e, true, nx, Vector3.RIGHT], [keep_n, false, 0, Vector3.FORWARD], [keep_s, false, nz, Vector3.BACK]]:
			if not side[0]:
				continue
			var along_z: bool = side[1]
			var at: int = side[2]
			var n: Vector3 = side[3]
			for u in (nz if along_z else nx):
				var sq_i := mini(at, nx - 1) if along_z else u
				var sq_j := u if along_z else mini(at, nz - 1)
				if not fill[sq_j * nx + sq_i]:
					continue
				var c0 := u * (nx + 1) + at if along_z else at * (nx + 1) + u
				var c1 := (u + 1) * (nx + 1) + at if along_z else at * (nx + 1) + u + 1
				var h0 := hv[c0]
				var h1 := hv[c1]
				if maxf(h0, h1) < 0.008:
					continue
				var p0 := Vector3(xs[at], h0, zs[u]) if along_z else Vector3(xs[u], h0, zs[at])
				var p1 := Vector3(xs[at], h1, zs[u + 1]) if along_z else Vector3(xs[u + 1], h1, zs[at])
				_sq(st, [p0, p1, Vector3(p1.x, 0, p1.z), Vector3(p0.x, 0, p0.z)], [n, n, n, n], [0.0, 0.0, h1, h0], long_x, uv2)
	else:
		# straight sides wherever ground meets a hole or the outline
		for j in nz + 1:   # walls facing -z / +z, along x
			var i := 0
			while i < nx:
				var a := fill[(j - 1) * nx + i] if j > 0 else 0
				var b := fill[j * nx + i] if j < nz else 0
				if a == b:
					i += 1
					continue
				var i0 := i
				while i < nx and (fill[(j - 1) * nx + i] if j > 0 else 0) == a and (fill[j * nx + i] if j < nz else 0) == b:
					i += 1
				var n := Vector3.BACK if a else Vector3.FORWARD
				var z := zs[j]
				_sq(st, [Vector3(xs[i0], top, z), Vector3(xs[i], top, z), Vector3(xs[i], 0, z), Vector3(xs[i0], 0, z)], [n, n, n, n], [0.0, 0.0, top, top], long_x, uv2)
		for i in nx + 1:   # walls facing -x / +x, along z
			var j := 0
			while j < nz:
				var a := fill[j * nx + i - 1] if i > 0 else 0
				var b := fill[j * nx + i] if i < nx else 0
				if a == b:
					j += 1
					continue
				var j0 := j
				while j < nz and (fill[j * nx + i - 1] if i > 0 else 0) == a and (fill[j * nx + i] if i < nx else 0) == b:
					j += 1
				var n := Vector3.RIGHT if a else Vector3.LEFT
				var x := xs[i]
				_sq(st, [Vector3(x, top, zs[j0]), Vector3(x, top, zs[j]), Vector3(x, 0, zs[j]), Vector3(x, 0, zs[j0])], [n, n, n, n], [0.0, 0.0, top, top], long_x, uv2)
	var mesh := st.commit()
	# collision: one box per rectangle of ground squares
	var boxes := []
	for r in _rects(fill, nx, nz):
		var ri: Rect2i = r
		boxes.append(Rect2(xs[ri.position.x], zs[ri.position.y], xs[ri.end.x] - xs[ri.position.x], zs[ri.end.y] - zs[ri.position.y]))
	# the ragged edge's map for the shader: 0 at the outline, 1 an edge's width in
	var tex: ImageTexture = null
	var info := []
	if soft:
		var bytes := PackedByteArray()
		bytes.resize(nx * nz)
		for at in d.size():
			bytes[at] = int(clampf(keepg[at] * 2.0 + 0.5, 0.0, 1.0) * 255.0)
		tex = ImageTexture.create_from_image(Image.create_from_data(nx, nz, false, Image.FORMAT_R8, bytes))
		info = [Vector2(-hx, -hz), Vector2(nx * s, nz * s)]
	var keep := func(pos: Vector3) -> bool:
		var i := int(floorf((pos.x + hx) / s))
		var j := int(floorf((pos.z + hz) / s))
		if i < 0 or j < 0 or i >= nx or j >= nz:
			return true   # (an edging set just outside the block)
		return d[j * nx + i] >= 0.15 and (not soft or keepg[j * nx + i] > 0.06)
	return [mesh, boxes, keep, tex, info]


# A box blur of radius r along x (or z), past the ends counting as 0 (or, at an end kept straight, as the end itself).
static func _box_blur(v: PackedFloat32Array, nx: int, nz: int, r: int, along_x: bool, keep_lo := false, keep_hi := false) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(v.size())
	var w := 1.0 / float(2 * r + 1)
	var n := nx if along_x else nz
	var lines := nz if along_x else nx
	var step := 1 if along_x else nx
	for ln in lines:
		var base := ln * nx if along_x else ln
		var first := v[base]
		var last := v[base + (n - 1) * step]
		var sum := 0.0
		for t in mini(r, n - 1) + 1:
			sum += v[base + t * step]
		if keep_lo:
			sum += first * r
		if keep_hi and r > n - 1:
			sum += last * (r - (n - 1))
		for t in n:
			out[base + t * step] = sum * w
			var add := t + r + 1
			var drop := t - r
			if add < n:
				sum += v[base + add * step]
			elif keep_hi:
				sum += last
			if drop >= 0:
				sum -= v[base + drop * step]
			elif keep_lo:
				sum -= first
	return out


# Rectangles covering every set square (greedy: as wide, then as deep, as they'll go).
static func _rects(grid: PackedByteArray, nx: int, nz: int) -> Array:
	var used := PackedByteArray()
	used.resize(nx * nz)
	var out := []
	for j in nz:
		var i := 0
		while i < nx:
			if not grid[j * nx + i] or used[j * nx + i]:
				i += 1
				continue
			var w := 1
			while i + w < nx and grid[j * nx + i + w] and not used[j * nx + i + w]:
				w += 1
			var h := 1
			var grow := true
			while grow and j + h < nz:
				for u in w:
					var at := (j + h) * nx + i + u
					if not grid[at] or used[at]:
						grow = false
						break
				if grow:
					h += 1
			for v in h:
				for u in w:
					used[(j + v) * nx + i + u] = 1
			out.append(Rect2i(i, j, w, h))
			i += w
	return out


# One square of a shaped block: two triangles wound to face along the normals; `deps` = depth below the top.
static func _sq(st: SurfaceTool, p: Array, n: Array, deps: Array, long_x: bool, uv2: Vector2) -> void:
	var a: Vector3 = p[0]
	var nn: Vector3 = (n[0] as Vector3) + (n[1] as Vector3) + (n[2] as Vector3) + (n[3] as Vector3)
	var order := [0, 1, 2, 0, 2, 3]
	if ((p[1] as Vector3) - a).cross((p[2] as Vector3) - a).dot(nn) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i in order:
		var v: Vector3 = p[i]
		st.set_normal(n[i])
		st.set_uv(Vector2(v.z if long_x else v.x, deps[i]))
		st.set_uv2(uv2)
		st.add_vertex(v)


# Parts are [MultiMesh, material, shadows] or [Mesh, material, shadows, where] (and, if it has one, how far it is drawn).
static func _add_parts(root: Node3D, parts: Array) -> void:
	for e in parts:
		var item: Array = e
		if item[0] is MultiMesh:
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = item[0]
			mmi.material_override = item[1]
			mmi.cast_shadow = item[2]
			if item.size() > 3 and float(item[3]) > 0.0:   # (small leaf cards in chunks that fade out far off: world_border.gd)
				mmi.visibility_range_end = float(item[3])
				mmi.visibility_range_end_margin = 10.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if item.size() > 4:   # (a bed's border, laid anew when its corners are round: ground_outline.gd)
				mmi.set_meta("border", true)
			root.add_child(mmi)
		else:
			var m := MeshInstance3D.new()
			m.mesh = item[0]
			m.material_override = item[1]
			m.cast_shadow = item[2]
			m.transform = item[3]
			if item.size() > 4:
				m.visibility_range_end = float(item[4])
				m.extra_cull_margin = 0.5   # (its cards open out from single points: peepers.gd)
			root.add_child(m)


static func _quality() -> int:
	return int(load("res://scripts/graphics.gd").quality)


# The snow_cover global shader parameter is registered with the grime material; ground_mix.gd's with it.
static func _globals() -> void:
	load("res://scripts/models.gd").grime_material()
	_mix().globals()


static var _mix_script: GDScript


static func _mix() -> GDScript:
	if _mix_script == null:
		_mix_script = load("res://scripts/ground_mix.gd")
	return _mix_script


# The grounds that share a text of SHADER (kinds that blend into each other have to: `mix_soft` in it). With all of them in one text it was by far
# the dearest look of the game: a graphics driver took 9 s for it on a first visit, for a usual one a tenth of a second or two, and Ash Island had it for
# one piece of crazy paving (Dec 30). Now half a second for most of them and three for SOFT, and a map has only those it needs.
# A new kind has to be in one of these, and its lines in SHADER between that one's #ifdef and #endif: tests/test_ground_parts.gd looks.
const PARTS := {"SOFT": [0, 1, 2, 5, 18, 19, 20, 22, 23, 24, 25, 27, 32], "BED": [3, 4, 17, 21, 26], "LOT": [6, 7, 8, 16], "SLAB": [9, 10, 15],
		"PAVED": [11, 12, 13, 14], "TILED": [28, 29], "LAVA": [30, 31], "HOLY": [33]}


# What to put behind SHADER's render_mode to get only the part with this kind (a number of _KIND_ID; another number: none of them), with or without
# the code of the Appearances.
static func part(id: int, worn := false) -> String:
	var out := "\n#define PART"
	for p: String in PARTS:
		if id in PARTS[p]:
			out += "\n#define " + p
	return out + ("\n#define WORN" if worn else "")


static func _shader(low: bool, id: int, worn: bool) -> Shader:
	var what := part(id, worn) + ("\n#define LOW" if low else "")
	if not _shaders.has(what):
		_shaders[what] = load("res://scripts/shader_ahead.gd").of(SHADER.replace("render_mode cull_back;", "render_mode cull_back;" + what))
	return _shaders[what]


# AI-made street surfaces (Ted, Dec 3: "ground first", after an eye-level before/after). The pictures were made on
# Ted's 4090 with SDXL (C:\devtools\imagegen: make_large.py made them, to_game_ground.py matched each one's average
# colour to this kind's procedural colour and wrote its height). kind -> [picture, metres per copy, relief depth].
# Not on Low graphics (the procedural surfaces are cheaper). `ai_textures = false` puts every kind back as it was.
static var ai_textures := true
const AI_DIR := "res://assets/textures/ground_ai/"
const AI := {"asphalt": ["asphalt", 2.0, 0.003], "parking": ["asphalt", 2.0, 0.003], "parking_spot": ["asphalt", 2.0, 0.003],
		"parking_accessible": ["asphalt", 2.0, 0.003], "parking_double": ["asphalt", 2.0, 0.003],
		"concrete": ["concrete", 2.0, 0.002], "sidewalk": ["concrete", 2.0, 0.0015],
		"paving": ["flagstones", 4.5, 0.008], "crazy": ["crazy", 5.0, 0.008], "cobbles": ["cobbles", 2.0, 0.02]}


# One material per kind, quality, colour and Appearance (nearly every block is uncoloured and as laid, so nearly
# all share one). The Appearance is a plain uniform, never a per-instance one (see the shader's header).
static func _mat(kind: String, q: int, color := Color.WHITE, wear := 0, variant := -1) -> ShaderMaterial:
	wear = wear if takes_wear(kind) else 0
	var key := "%s|%d|%s|%d|%d" % [kind, 0 if q == 0 else 1, color.to_html(false), wear, variant]
	if not _mats.has(key):
		if _mats.size() > 400:   # (dragging the colour picker makes one per colour passed through)
			_mats.clear()
		var m := ShaderMaterial.new()
		if kind == "holy_pool":
			m.shader = load("res://scripts/holy_water.gd").shader(m, q == 0)
		else:
			m.shader = preload("res://scripts/ash_ground.gd").shader(m, kind, q == 0) if kind in ["lava_flags", "lava_pool"] else _shader(q == 0, _KIND_ID[kind], wear > 0)
		m.set_shader_parameter("kind", _KIND_ID[kind])
		var lc := color.srgb_to_linear()
		m.set_shader_parameter("tint", Vector3(lc.r, lc.g, lc.b))
		m.set_shader_parameter("wear", wear)
		if variant >= 0:
			if TILES.has(kind):
				m.set_shader_parameter("stone_look", variant)
			elif kind != "flowerbed":
				m.set_shader_parameter("grow", GrassGrowth.shade(variant))
		if ai_textures and q != 0 and AI.has(kind):
			var ai: Array = AI[kind]
			m.set_shader_parameter("ai_col", load(AI_DIR + ai[0] + ".png"))
			m.set_shader_parameter("ai_h", load(AI_DIR + ai[0] + "_h.png"))
			m.set_shader_parameter("ai_tile", ai[1])
			m.set_shader_parameter("ai_depth", ai[2])
		_mats[key] = m
	return _mats[key]


# ---- the block mesh: a box with a rounded top edge. UV.x = across the long axis, UV.y = depth below the top ----

# How far a box's top edge is rounded off (the shoulder).
static func _shoulder(sz: Vector3, bevel: float) -> float:
	if bevel > 0.0:
		return minf(bevel, sz.y * 0.45)
	return minf(clampf(minf(sz.x, sz.z) * 0.035, 0.02, 0.07), sz.y * 0.45)


# Where two earthy blocks butt together, their rounded shoulders made a groove down the join with the land showing
# in it: a hard straight line between two surfaces that otherwise blend (Ted, Dec 6). ground_mix.gd works out which
# sides meet other ground at about the same height (`mask`: 1 +x, 2 -x, 4 +z, 8 -z) and those sides are squared off
# here: the top is stretched out to the edge and that side's shoulder folded flat into it. Works on the block as it
# is (bent over the land or not), from its first mesh, so it can change back when the neighbour goes. With round corners it
# fades out round the curve; a cropped side has no shoulder, and the wall under the cut goes up with the shoulder it ends in.
static func square_sides(root: Node3D, mask: int) -> void:
	var mi := root.get_node_or_null("Block") as MeshInstance3D
	if mi == null or not root.has_meta("box") or int(root.get_meta("box_sq", 0)) == mask:
		return
	if not root.has_meta("box_mesh0"):
		root.set_meta("box_mesh0", mi.mesh)
	var src := root.get_meta("box_mesh0") as ArrayMesh
	root.set_meta("box_sq", mask)
	var draped := root.has_meta("drape_t")
	if mask == 0 or src == null:
		mi.mesh = src
	else:
		var bx: Array = root.get_meta("box")
		var sz: Vector3 = bx[0]
		var b := _shoulder(sz, float(bx[1]))
		var top := sz.y
		var ext := [sz.x * 0.5, sz.z * 0.5]
		var arr := src.surface_get_arrays(0)
		var v: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cols: PackedColorArray = (arr[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate() if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var t: Dictionary = root.get_meta("drape_t", {})
		var xf: Transform3D = root.get_meta("drape_xf", Transform3D())
		var base: float = root.get_meta("drape_base", 0.0)
		var h: PackedFloat32Array = _drape().heights(t) if draped else PackedFloat32Array()
		var ter: GDScript = load("res://scripts/terrain.gd")
		var runs: Array = root.get_meta("box_sides", [])
		for k in v.size():
			var u := v[k]
			if draped:
				var w0 := xf * Vector3(u.x, 0.0, u.z)
				u.y -= ter.height_at(t, h, w0.x, w0.z) - base
			var n: Vector3 = nrm[k]
			if draped and k < cols.size():
				var c := cols[k]
				n = Vector3(c.r * 2.0 - 1.0, c.g * 2.0 - 1.0, c.b * 2.0 - 1.0)
			for s in 4:
				if mask & (1 << s) == 0:
					continue
				var ax := 0 if s < 2 else 2
				var sg := 1.0 if s % 2 == 0 else -1.0
				var e: float = ext[0 if s < 2 else 1]
				var cc := u[ax] * sg
				var by := 1.0 if runs.is_empty() else Outline.share(runs[s], u[2 - ax], ext[1 if s < 2 else 0])
				if cc > 0.0:
					u[ax] = sg * lerpf(cc, minf(cc * e / maxf(e - b, 0.001), e), by)
				if (n[ax] * sg > 0.01 or (not runs.is_empty() and cc > e - b - 0.001 and Outline.cut_face(runs, n))) and u.y > top - b - 0.001:
					u.y = lerpf(u.y, top, by)   # (this side's shoulder, folded into the top's edge)
					if k < cols.size():
						cols[k] = Color(0.5, 1.0, 0.5, cols[k].a)
			if draped:
				var w1 := xf * Vector3(u.x, 0.0, u.z)
				u.y += ter.height_at(t, h, w1.x, w1.z) - base
			v[k] = u
		arr[Mesh.ARRAY_VERTEX] = v
		if not cols.is_empty():
			arr[Mesh.ARRAY_COLOR] = cols
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mi.mesh = out
	if draped:   # (walked on: the bent mesh itself)
		var body := root.get_node_or_null("Body") as StaticBody3D
		if body:
			for c in body.get_children():
				c.free()
			var cs := CollisionShape3D.new()
			cs.shape = (mi.mesh as ArrayMesh).create_trimesh_shape()
			body.add_child(cs)


static var _drape_script: GDScript
static func _drape() -> GDScript:
	if _drape_script == null:
		_drape_script = load("res://scripts/drape.gd")
	return _drape_script


static func _box_mesh(sz: Vector3, bevel := 0.0) -> ArrayMesh:
	var key := "%.3f|%.3f|%.3f|%.3f" % [sz.x, sz.y, sz.z, bevel]
	if _meshes.has(key):
		return _meshes[key]
	var hx := sz.x / 2.0
	var hz := sz.z / 2.0
	var top := sz.y
	var b := _shoulder(sz, bevel)
	var long_x := sz.x >= sz.z
	var rings := []    # [inset, y, horizontal normal part, vertical normal part]
	for i in 4:
		var a := PI / 2.0 * float(i) / 3.0
		rings.append([b * (1.0 - sin(a)), top - b * (1.0 - cos(a)), sin(a), cos(a)])
	rings.append([0.0, 0.0, 1.0, 0.0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad_size = Vector2(sz.x, sz.z)
	# top
	var t0: float = rings[0][0]
	_quad(st, [Vector3(-hx + t0, top, -hz + t0), Vector3(hx - t0, top, -hz + t0), Vector3(hx - t0, top, hz - t0), Vector3(-hx + t0, top, hz - t0)],
			[Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], top, long_x)
	# sides: [outward, along, half-length along, half-extent outward]
	var faces := [[Vector3.RIGHT, Vector3.BACK, hz, hx], [Vector3.LEFT, Vector3.BACK, hz, hx],
			[Vector3.BACK, Vector3.RIGHT, hx, hz], [Vector3.FORWARD, Vector3.RIGHT, hx, hz]]
	for f in faces:
		var fa: Array = f
		var d: Vector3 = fa[0]
		var t: Vector3 = fa[1]
		var ln: float = fa[2]
		var ex: float = fa[3]
		for r in rings.size() - 1:
			var r0: Array = rings[r]
			var r1: Array = rings[r + 1]
			var n0: Vector3 = (d * float(r0[2]) + Vector3.UP * float(r0[3])).normalized()
			var n1: Vector3 = (d * float(r1[2]) + Vector3.UP * float(r1[3])).normalized()
			var i0: float = r0[0]
			var i1: float = r1[0]
			var y0: float = r0[1]
			var y1: float = r1[1]
			var a0 := d * (ex - i0) - t * (ln - i0) + Vector3.UP * y0
			var b0 := d * (ex - i0) + t * (ln - i0) + Vector3.UP * y0
			var a1 := d * (ex - i1) - t * (ln - i1) + Vector3.UP * y1
			var b1 := d * (ex - i1) + t * (ln - i1) + Vector3.UP * y1
			_quad(st, [a0, b0, b1, a1], [n0, n0, n1, n1], top, long_x)
	# bottom
	_quad(st, [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)],
			[Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], top, long_x)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh


# How high a fresh grave's mound stands at (x, z): heaped along the middle, falling away to the edges, lumpy.
static func _mound_height(x: float, z: float, sz: Vector3) -> float:
	var u := clampf(absf(x) / (sz.x * 0.5), 0.0, 1.0)
	var v := clampf(absf(z) / (sz.z * 0.5), 0.0, 1.0)
	var heap := (1.0 - pow(u, 2.6)) * (1.0 - pow(v, 4.0))
	var lumps := 0.07 * sin(x * 9.0 + z * 5.0) + 0.05 * sin(z * 13.0 - x * 7.0) + 0.04 * sin(x * 23.0 + 1.7)
	return maxf(sz.y * heap * (0.86 + lumps), 0.012)


# The mound itself: a sheet over the plot, heaped up (the dirt shader paints it: its top everywhere).
static func _mound_mesh(sz: Vector3) -> ArrayMesh:
	var key := "mound|%.3f|%.3f|%.3f" % [sz.x, sz.y, sz.z]
	if _meshes.has(key):
		return _meshes[key]
	var nx := clampi(int(sz.x / 0.07), 6, 40)
	var nz := clampi(int(sz.z / 0.07), 6, 60)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz + 1:
		for i in nx + 1:
			var x := -sz.x * 0.5 + sz.x * i / nx
			var z := -sz.z * 0.5 + sz.z * j / nz
			var edge := i == 0 or j == 0 or i == nx or j == nz
			st.set_uv(Vector2(z if sz.x >= sz.z else x, 0.0))
			st.set_uv2(Vector2(sz.x, sz.z))
			st.add_vertex(Vector3(x, -0.01 if edge else _mound_height(x, z, sz), z))   # (its rim in the ground: at 0 its corners lay flat in the lawn)
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			for idx in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:   # (clockwise seen from above: Godot's front)
				st.add_index(idx)
	st.generate_normals()
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh


static var _quad_size := Vector2.ZERO


# Two triangles, wound so they face along the given normal (Godot: clockwise = front).
static func _quad(st: SurfaceTool, p: Array, n: Array, top: float, long_x: bool) -> void:
	var a: Vector3 = p[0]
	var b: Vector3 = p[1]
	var c: Vector3 = p[2]
	var nn: Vector3 = (n[0] as Vector3) + (n[2] as Vector3)
	var order := [0, 1, 2, 0, 2, 3]
	if (b - a).cross(c - a).dot(nn) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i in order:
		var v: Vector3 = p[i]
		st.set_normal(n[i])
		st.set_uv(Vector2(v.z if long_x else v.x, top - v.y))
		st.set_uv2(_quad_size)   # (the whole block's size: see the shader's `bs`)
		st.add_vertex(v)


# ---- extras ----

static func _get_extras(kind: String, sz: Vector3, q: int, variant := -1, color := Color.WHITE) -> Array:
	if TILES.has(kind):
		return []
	if kind == "bark_chips":
		return load("res://scripts/bark_chips.gd").extras(sz, q, color)
	var key := "%s|%.3f|%.3f|%.3f|%d" % [kind, sz.x, sz.y, sz.z, q] + ("|%d" % variant if variant >= 0 else "")
	if not _extras.has(key):
		while _extras.size() >= EDGES_KEPT:   # (the slider dragged up and down, a block pulled about)
			_extras.erase(_extras.keys()[0])
		_extras[key] = _build_extras(kind, sz, q, variant) if variant < 0 or kind == "flowerbed" else GrassGrowth.extras(variant, sz, q)
	return _extras[key]


static func _build_extras(kind: String, sz: Vector3, q: int, variant := -1) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%.2f|%.2f|%.2f" % [kind, sz.x, sz.y, sz.z])
	var area := sz.x * sz.z
	var top := sz.y
	var no_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	match kind:
		"parking":
			# a concrete wheel stop at the back of every whole stall
			var stop := BoxMesh.new()
			stop.size = Vector3(1.7, 0.12, 0.2)
			var conc := StandardMaterial3D.new()
			conc.albedo_color = Color(0.72, 0.71, 0.68)
			Surfaces.apply(conc, "stone")
			var rows := [[-sz.z * 0.5 + 0.75, 0.0]]
			if sz.z >= 10.5:
				rows.append([sz.z * 0.5 - 0.75, PI])
			var n := int(floor((sz.x - END_MARGIN * 2.0) / STALL_W + 0.001))
			for row in rows:
				for i in n:
					var x := -sz.x * 0.5 + END_MARGIN + (i + 0.5) * STALL_W
					out.append([stop, conc, GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
							Transform3D(Basis(Vector3.UP, row[1]), Vector3(x, top + 0.06, row[0]))])
		"parking_spot", "parking_accessible":
			var stop1 := BoxMesh.new()
			stop1.size = Vector3(1.7, 0.12, 0.2)
			var conc1 := StandardMaterial3D.new()
			conc1.albedo_color = Color(0.72, 0.71, 0.68)
			Surfaces.apply(conc1, "stone")
			var sw := minf(STALL_W, sz.x) if kind == "parking_accessible" else sz.x
			out.append([stop1, conc1, GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
					Transform3D(Basis(), Vector3(-sz.x * 0.5 + sw * 0.5, top + 0.06, -sz.z * 0.5 + 0.75))])
			if kind == "parking_accessible" and sz.x >= 6.4:   # (two spots, the aisle between: a stop at the head of each)
				out.append([stop1, conc1, GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
						Transform3D(Basis(), Vector3(sz.x * 0.5 - sw * 0.5, top + 0.06, -sz.z * 0.5 + 0.75))])
		"grass":
			if q >= 1:
				var n := clampi(int(area * (15.0 if q >= 2 else 5.0)), 0, 900 if q >= 2 else 260)   # (Nov 27: thicker)
				if n >= 2:
					var xf := []
					var cols := []
					for i in n:
						var pos := Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.12), top, rng.randf_range(-0.5, 0.5) * (sz.z - 0.12))
						var s := rng.randf_range(0.6, 1.1)
						xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.0), s)), pos))
						var sh := rng.randf_range(0.8, 1.15)
						cols.append(Color(sh * rng.randf_range(0.95, 1.08), sh, sh * rng.randf_range(0.85, 1.0)))
					out.append([_multi(NatureLook._tuft(), xf, cols), _tufts_mat(), no_shadow])
				# clover and tiny wildflowers dotted through it
				var fn := clampi(int(area * (1.2 if q >= 2 else 0.4)), 0, 80)
				if fn >= 1:
					var fxf := []
					var fcols := []
					for i in fn:
						var pos := Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.15), top + 0.06, rng.randf_range(-0.5, 0.5) * (sz.z - 0.15))
						fxf.append(Transform3D(Basis().scaled(Vector3(1.0, 0.5, 1.0) * rng.randf_range(0.018, 0.03)), pos - Vector3(0, 0.035, 0)))
						fcols.append([Color(0.98, 0.97, 0.92), Color(0.98, 0.85, 0.2), Color(0.75, 0.55, 0.9)][rng.randi() % 3])
					out.append([_multi(Flora.wild_flower(), fxf, fcols), Flora.material(), no_shadow])
		"grass_messy", "grass_meadow":   # (Ted, Dec 13: unkempt grass, a wild meadow with flowers)
			out.append_array(load("res://scripts/flora_meadow.gd").extras(kind, sz, rng, q))
		"dirt":
			if q >= 1:
				var n := clampi(int(area * (9.0 if q >= 2 else 3.0)), 0, 320 if q >= 2 else 100)   # (Nov 27: more clods)
				if n >= 1:
					var xf := []
					var cols := []
					for i in n:
						var pos := Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.1), top, rng.randf_range(-0.5, 0.5) * (sz.z - 0.1))
						var s := rng.randf_range(0.05, 0.11)
						xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(1.0, 1.5), s * 0.6, s)), pos))
						var v := rng.randf_range(0.8, 1.15)
						cols.append(Color(0.44 * v, 0.29 * v, 0.18 * v))
					out.append([_multi(_rock(true), xf, cols), _clods_mat(), no_shadow])
				# pebbles, and the odd weed pushing through
				var pn := clampi(int(area * 2.0), 0, 80)
				var pxf := []
				var pcols := []
				for i in pn:
					var s := rng.randf_range(0.025, 0.05)
					pxf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.7, s)), Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.1), top, rng.randf_range(-0.5, 0.5) * (sz.z - 0.1))))
					var gv := rng.randf_range(0.5, 0.75)
					pcols.append(Color(gv, gv * 0.96, gv * 0.9))
				if pn >= 1:
					out.append([_multi(_rock(true), pxf, pcols), _stones_mat(), no_shadow])
				var wn := clampi(int(area * 0.5), 0, 30)
				if wn >= 1:
					var wxf := []
					var wcols := []
					for i in wn:
						var s := rng.randf_range(0.4, 0.8)
						wxf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.15), top, rng.randf_range(-0.5, 0.5) * (sz.z - 0.15))))
						wcols.append(Color(0.75, 0.8, 0.55))
					out.append([_multi(NatureLook._tuft(), wxf, wcols), _tufts_mat(), no_shadow])
		"gravel":
			if q >= 1:
				var n := clampi(int(area * (1.6 if q >= 2 else 0.7)), 0, 60 if q >= 2 else 24)
				if n >= 1:
					var xf := []
					var cols := []
					for i in n:
						var pos := Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.12), top - 0.005, rng.randf_range(-0.5, 0.5) * (sz.z - 0.12))
						var s := rng.randf_range(0.04, 0.08)
						xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.6, s)), pos))
						var g := rng.randf_range(0.5, 0.8)
						cols.append(Color(g, g * rng.randf_range(0.93, 1.0), g * rng.randf_range(0.82, 0.98)))
					out.append([_multi(_rock(true), xf, cols), _stones_mat(), no_shadow])
		"grave_mound":
			# clods and stones turned up by the spade, lying on the heap
			var gn := clampi(int(area * 26.0), 6, 220)
			var gxf := []
			var gcols := []
			for i in gn:
				var gx := rng.randf_range(-0.46, 0.46) * sz.x
				var gz := rng.randf_range(-0.46, 0.46) * sz.z
				var gs := rng.randf_range(0.03, 0.085)
				gxf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(gs * rng.randf_range(1.0, 1.5), gs * 0.7, gs)),
						Vector3(gx, _mound_height(gx, gz, sz) - gs * 0.1, gz)))
				var gv := rng.randf_range(0.7, 1.1)
				gcols.append(Color(0.36 * gv, 0.24 * gv, 0.15 * gv) if rng.randf() < 0.8 else Color(0.5 * gv, 0.48 * gv, 0.45 * gv))
			out.append([_multi(_rock(true), gxf, gcols), _clods_mat(), no_shadow])
		"landscaping":
			var edge := 0.16
			_stone_edging(out, sz, rng, edge)
			_plants(out, sz, rng, edge + 0.05, clampi(int(area / 1.6), 1, 16), clampi(int(area * 1.2), 1, 26), q)   # (Nov 27: fuller beds)
			if q >= 1:
				var rn := clampi(int(area / 3.0), 0, 8)
				var rxf := []
				var rcols := []
				for i in rn:
					var s := rng.randf_range(0.1, 0.22)
					rxf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.7, s)), Vector3(rng.randf_range(-0.4, 0.4) * sz.x, top, rng.randf_range(-0.4, 0.4) * sz.z)))
					var gv := rng.randf_range(0.5, 0.7)
					rcols.append(Color(gv, gv * 0.97, gv * 0.93))
				if rn >= 1:
					out.append([_multi(_rock(), rxf, rcols), _stones_mat(), shadow])   # a few landscaping boulders
		"earth", "earth_rocky", "earth_weeds":
			if q >= 1:
				var many := 2.0 if q >= 2 else 1.0
				_pebbles(out, sz, rng, clampi(int(area * 0.5 * many), 0, 30), 0.025, 0.05, [Color(0.3, 0.3, 0.27), Color(0.42, 0.4, 0.36)], false)
				if kind == "earth_rocky":   # stones and a few rocks you can see the shape of
					_pebbles(out, sz, rng, clampi(int(area * 1.5 * many), 1, 90), 0.04, 0.09, [Color(0.25, 0.28, 0.24), Color(0.4, 0.4, 0.36)], false)
					_pebbles(out, sz, rng, clampi(int(area * 0.35), 1, 16), 0.1, 0.2, [Color(0.3, 0.32, 0.28), Color(0.45, 0.44, 0.4)], true)
				if kind == "earth_weeds":   # weeds pushing up through it
					var wn := clampi(int(area * 3.0 * many), 1, 200)
					var wxf := []
					var wcols := []
					for i in wn:
						var s := rng.randf_range(0.5, 1.0)
						wxf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.2), s)),
								Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.15), top, rng.randf_range(-0.5, 0.5) * (sz.z - 0.15))))
						var g := rng.randf_range(0.85, 1.15)
						wcols.append(Color(0.6 * g, 0.8 * g, 0.45 * g))
					out.append([_multi(NatureLook._tuft(), wxf, wcols), _tufts_mat(), no_shadow])
		"grave_earth":
			if q >= 1:
				_pebbles(out, sz, rng, clampi(int(area * 2.0), 1, 80), 0.03, 0.06, [Color(0.85, 0.83, 0.78), Color(0.7, 0.68, 0.64)], false)
				_pebbles(out, sz, rng, clampi(int(area * (6.0 if q >= 2 else 2.0)), 1, 200), 0.04, 0.09, [Color(0.36, 0.21, 0.13), Color(0.3, 0.18, 0.11)], false, _clods_mat())
		"stepping_stones":
			if q >= 1:   # tufts in the joints, here and there
				var tn := clampi(int(area * (2.0 if q >= 2 else 0.8)), 1, 120)
				var txf := []
				var tcols := []
				for i in tn:
					var s := rng.randf_range(0.4, 0.7)
					txf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.6, s)),
							Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - 0.15), top - 0.01, rng.randf_range(-0.5, 0.5) * (sz.z - 0.15))))
					tcols.append(Color(0.75, 0.85, 0.5))
				out.append([_multi(NatureLook._tuft(), txf, tcols), _tufts_mat(), no_shadow])
		"hell_bed":
			_hell_bed(out, sz, rng, q)
		"hell_cinders":
			if q >= 1:
				var hn := clampi(int(area * 3.0), 1, 120)
				var hxf := []
				var hcols := []
				for i in hn:
					var s := rng.randf_range(0.03, 0.09)
					hxf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.8, s)), Vector3(rng.randf_range(-0.47, 0.47) * sz.x, top, rng.randf_range(-0.47, 0.47) * sz.z)))
					var gv := rng.randf_range(0.1, 0.22)
					hcols.append(Color(gv, gv * 0.95, gv * 0.93))
				out.append([_multi(_rock(true), hxf, hcols), _stones_mat(), no_shadow])
		"flowerbed":
			var edge := 0.08
			_timber_edging(out, sz, edge)
			_plants(out, sz, rng, edge + 0.04, clampi(int(area / 8.0), 0, 3), clampi(int(area * 4.0), 3, 52), q, FlowerColors.pick(kind, variant))
	return out


# The hell bed's border (Ted, Dec 6: "make them look like real bones"): flora_bones.gd's thigh, shin and arm bones and
# runs of vertebrae laid end to end round the edge, each its own length (never stretched), the odd one turned the
# other way, and a skull at a corner or two (sparingly). Long sides use bigger bones rather than more of them.
static func _bone_border(out: Array, sz: Vector3, rng: RandomNumberGenerator) -> void:
	var FB = load("res://scripts/flora_bones.gd")
	var EF = load("res://scripts/evil_flora.gd")
	var top := sz.y
	var hx := sz.x * 0.5 - 0.075
	var hz := sz.z * 0.5 - 0.075
	var per := {}   # border kind -> [transforms, colours]
	var put := func(kind: String, xf: Transform3D, tone: float) -> void:
		if not per.has(kind):
			per[kind] = [[], []]
		per[kind][0].append(xf)
		per[kind][1].append(Color(tone, tone, tone * rng.randf_range(0.95, 1.0)))
	var corners := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var skulls := {rng.randi() % 4: true}
	if (sz.x + sz.z) * 2.0 > 14.0:
		skulls[(skulls.keys()[0] + 2) % 4] = true
	var pool := ["femur", "femur", "femur", "shin", "shin", "arm", "femur_old", "spine", "femur", "shin"]
	for side in 4:
		var a: Vector3 = corners[side]
		var b: Vector3 = corners[(side + 1) % 4]
		var mid := (a + b) * 0.5
		var outward := Vector3(signf(mid.x) if absf(mid.x) > 0.01 else 0.0, 0, signf(mid.z) if absf(mid.z) > 0.01 else 0.0)
		var dir := (b - a).normalized()
		var bas := Basis(Vector3.UP.cross(outward), Vector3.UP, outward)
		var len := a.distance_to(b)
		var lo := 0.11 if skulls.has(side) else 0.0          # (room for the skull at this side's first corner)
		var hi := 0.11 if skulls.has((side + 1) % 4) else 0.0
		var run := len - lo - hi
		var kinds := []
		var sum := 0.0
		while sum < run and kinds.size() < 14:   # (past 14 a side, bigger bones: triangles)
			var k: String = pool[rng.randi() % pool.size()]
			kinds.append(k)
			sum += float(FB.BORDER_LEN[k]) + 0.012
		if kinds.size() > 1 and sum - run > float(FB.BORDER_LEN[kinds[-1]]) * 0.5:
			sum -= float(FB.BORDER_LEN[kinds[-1]]) + 0.012
			kinds.pop_back()
		var k_scale := clampf(run / maxf(sum, 0.01), 0.8, 2.0)
		var at := lo + (run - sum * k_scale) * 0.5
		for k: String in kinds:
			var l := (float(FB.BORDER_LEN[k]) + 0.012) * k_scale
			var s := k_scale * rng.randf_range(0.95, 1.03)
			var flip := Basis(Vector3.UP, PI) if rng.randf() < 0.4 else Basis()
			var turn := Basis(Vector3.UP, rng.randf_range(-0.05, 0.05))
			var p := a + dir * (at + l * 0.5) + outward * rng.randf_range(-0.008, 0.008)
			put.call(k, Transform3D(bas * turn * flip * Basis.from_scale(Vector3.ONE * s), p + Vector3(0, top - 0.003, 0)), rng.randf_range(0.86, 1.04))
			at += l
	for c: int in skulls:
		var p: Vector3 = corners[c]
		var look := Vector3(signf(p.x), 0, signf(p.z)).normalized()
		var bas := Basis(Vector3.UP.cross(look).normalized(), Vector3.UP, look) * Basis(Vector3.UP, rng.randf_range(-0.4, 0.4))
		put.call("skull", Transform3D(bas, p - look * 0.02 + Vector3(0, top - 0.004, 0)), rng.randf_range(0.9, 1.0))
	for k: String in per:
		out.append([_multi(FB.border(k), per[k][0], per[k][1]), EF.material(0), GeometryInstance3D.SHADOW_CASTING_SETTING_ON, 0.0, true])


# A hell garden bed (Ted, Dec 2): a border of old bones laid end to end (big ones, knuckles out), hell's flowers in
# clumps and the odd thornbush (evil_flora.gd's own meshes, so they match what Creative places).
static func _hell_bed(out: Array, sz: Vector3, rng: RandomNumberGenerator, q: int) -> void:
	var EF = load("res://scripts/evil_flora.gd")
	var top := sz.y
	var hx := sz.x * 0.5 - 0.06
	var hz := sz.z * 0.5 - 0.06
	_bone_border(out, sz, rng)
	var kinds := ["evil_lily", "evil_grass", "evil_eyes", "evil_toadstools", "evil_rose", "evil_grass", "evil_fingers", "evil_lily", "evil_grass"]
	var taken := []
	var per := {}
	var n2 := clampi(int(sz.x * sz.z * 1.5), 2, 7)   # (each is a whole plant: a few clumps, not a carpet)
	for i in n2:
		var kind: String = kinds[i % kinds.size()]
		var r := 0.3
		var p := _spot(rng, hx - 0.15 - r * 0.5, hz - 0.15 - r * 0.5, r, taken)
		if p.x > 1e5:
			continue
		taken.append([p, r])
		if not per.has(kind):
			per[kind] = []
		var s := rng.randf_range(0.8, 1.1) * (0.85 if kind != "evil_bush_small" else 1.0)
		per[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, top - 0.01, p.y)))
	for kind: String in per:
		var cols := []
		for x in per[kind]:
			cols.append(Color.WHITE)
		out.append([_multi(EF.mesh(kind), per[kind], cols), EF.material(0), GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF])


# Little stones (or clods) scattered over a block's top, coloured between the two given.
static func _pebbles(out: Array, sz: Vector3, rng: RandomNumberGenerator, n: int, s0: float, s1: float, cols: Array, shadow: bool,
		mat: Material = null) -> void:
	if n < 1:
		return
	var xf := []
	var cc := []
	for i in n:
		var s := rng.randf_range(s0, s1)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(1.0, 1.4), s * 0.6, s)),
				Vector3(rng.randf_range(-0.5, 0.5) * (sz.x - s * 3.0), sz.y - s * 0.1, rng.randf_range(-0.5, 0.5) * (sz.z - s * 3.0))))
		cc.append((cols[0] as Color).lerp(cols[1], rng.randf()) * rng.randf_range(0.9, 1.1))
	out.append([_multi(_rock(not shadow), xf, cc), mat if mat else _stones_mat(),
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF])


static func _multi(mesh: Mesh, xf: Array, cols: Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	load("res://scripts/multi_fill.gd").fill(mm, xf, cols)
	return mm


# A ring of chunky stones around the top, half sunk into the mulch.
static func _stone_edging(out: Array, sz: Vector3, rng: RandomNumberGenerator, w: float) -> void:
	var xf := []
	var cols := []
	var top := sz.y
	var hx := sz.x / 2.0 - w / 2.0 - 0.01
	var hz := sz.z / 2.0 - w / 2.0 - 0.01
	# walk the rectangle's perimeter
	var lines := [[Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz)], [Vector3(hx, 0, -hz), Vector3(hx, 0, hz)],
			[Vector3(hx, 0, hz), Vector3(-hx, 0, hz)], [Vector3(-hx, 0, hz), Vector3(-hx, 0, -hz)]]
	for l in lines:
		var la: Array = l
		var a: Vector3 = la[0]
		var b: Vector3 = la[1]
		var len := a.distance_to(b)
		var n := maxi(1, int(round(len / 0.2)))
		var dir := (b - a).normalized()
		for i in n:
			var p := a.lerp(b, float(i) / float(n))
			var s := rng.randf_range(0.85, 1.1)
			var rot := atan2(-dir.z, dir.x)    # lengthwise along the edge
			var basis := Basis(Vector3.UP, rot + rng.randf_range(-0.2, 0.2)).scaled(Vector3(0.12 * s, 0.075 * s * rng.randf_range(0.85, 1.15), 0.085 * s))
			xf.append(Transform3D(basis, p + Vector3(0, top + 0.012, 0)))
			var g := rng.randf_range(0.42, 0.6)
			cols.append(Color(g, g * rng.randf_range(0.95, 1.0), g * rng.randf_range(0.86, 0.97)))
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	out.append([_multi(_rock(true), xf, cols), _stones_mat(), shadow, 0.0, true])   # (hundreds round a big bed: the lighter stone)


# Four timber boards standing round the edge (lapped at the corners).
static func _timber_edging(out: Array, sz: Vector3, w: float) -> void:
	var hgt := 0.16
	var y := sz.y - 0.06 + hgt / 2.0
	# (the wood grain runs along the mesh's y, so each board is built standing up and laid down)
	var along_x := Basis(Vector3.BACK, PI / 2.0)
	var along_z := Basis(Vector3.RIGHT, PI / 2.0)
	var boards := [[Vector3(hgt, sz.x, w), along_x, Vector3(0, y, -sz.z / 2.0 + w / 2.0)], [Vector3(hgt, sz.x, w), along_x, Vector3(0, y, sz.z / 2.0 - w / 2.0)],
			[Vector3(w, sz.z - w * 2.0, hgt), along_z, Vector3(-sz.x / 2.0 + w / 2.0, y, 0)], [Vector3(w, sz.z - w * 2.0, hgt), along_z, Vector3(sz.x / 2.0 - w / 2.0, y, 0)]]
	for bd in boards:
		var ba: Array = bd
		var bm := BoxMesh.new()
		bm.size = ba[0]
		out.append([bm, _timber_mat(), GeometryInstance3D.SHADOW_CASTING_SETTING_ON, Transform3D(ba[1], ba[2])])


# Shrubs and flower clusters scattered on the bed (kept off the edging and off each other).
static func _plants(out: Array, sz: Vector3, rng: RandomNumberGenerator, margin: float, shrubs: int, flowers: int, q: int, pick := []) -> void:
	var top := sz.y
	var hx := sz.x / 2.0 - margin
	var hz := sz.z / 2.0 - margin
	if hx <= 0.05 or hz <= 0.05:
		return
	var taken := []    # [Vector2, radius]
	var bush_xf := []
	var bush_col := []
	var beds := {}      # species -> [transforms, colours]
	var shrub_greens := [Color(0.2, 0.42, 0.14), Color(0.16, 0.36, 0.17), Color(0.3, 0.46, 0.16), Color(0.22, 0.4, 0.24)]
	var petals := [Color(0.95, 0.35, 0.5), Color(1.0, 0.82, 0.25), Color(0.96, 0.95, 1.0), Color(0.62, 0.4, 0.9), Color(1.0, 0.5, 0.22), Color(0.9, 0.2, 0.25)]
	for i in shrubs:
		var r := minf(rng.randf_range(0.22, 0.4), minf(hx, hz))
		var p := _spot(rng, hx - r * 0.6, hz - r * 0.6, r, taken)
		if p.x > 1e5:
			continue
		taken.append([p, r])
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * rng.randf_range(0.75, 0.95), r))
		bush_xf.append(Transform3D(basis, Vector3(p.x, top + r * 0.35, p.y)))
		bush_col.append(shrub_greens[rng.randi() % shrub_greens.size()])
	for i in flowers:
		var r := minf(rng.randf_range(0.1, 0.16), minf(hx, hz))
		var p := _spot(rng, hx - r * 0.5, hz - r * 0.5, r, taken)
		if p.x > 1e5:
			continue
		taken.append([p, r])
		# a clump of one kind, in one colour or near it (Ted, Dec 1: flowers with petals; it was a green lump with
		# coloured beads on it)
		var kind: String = Flora.BED[rng.randi() % Flora.BED.size()]
		var pc: Color = petals[rng.randi() % petals.size()]
		if not pick.is_empty():
			pc = pick[i % pick.size()]
		if not beds.has(kind):
			beds[kind] = [[], []]
		var heads := rng.randi_range(4, 7) if q >= 1 else 3
		for k in heads:
			var a := TAU * float(k) / float(heads) + rng.randf_range(-0.4, 0.4)
			var d := r * rng.randf_range(0.1, 0.95)
			var s := rng.randf_range(0.17, 0.25) * (0.8 + r * 1.8)
			beds[kind][0].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s)), Vector3(p.x + cos(a) * d, top - 0.004, p.y + sin(a) * d)))
			beds[kind][1].append(pc * rng.randf_range(0.88, 1.08))
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if not bush_xf.is_empty():
		out.append([_multi(Flora.shrub(), bush_xf, bush_col), null, shadow])
	for kind: String in beds:
		out.append([_multi(Flora.bed_flower(kind), beds[kind][0], beds[kind][1]), Flora.material(), shadow if q >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF])


# A free spot (x, z) inside +-hx, +-hz not overlapping taken ones, or a huge vector when none is found.
static func _spot(rng: RandomNumberGenerator, hx: float, hz: float, r: float, taken: Array) -> Vector2:
	for attempt in 12:
		var p := Vector2(rng.randf_range(-maxf(hx, 0.0), maxf(hx, 0.0)), rng.randf_range(-maxf(hz, 0.0), maxf(hz, 0.0)))
		var ok := true
		for t in taken:
			var ta: Array = t
			if p.distance_to(ta[0]) < (r + float(ta[1])) * 0.85:
				ok = false
				break
		if ok:
			return p
	return Vector2(1e6, 1e6)


# ---- edgings (Ted, Nov 28): a thin line of something along the block's longer side ----
# Everything is placed with a seed from the kind and size, like the other extras, so the same edging always
# looks the same, on every screen. One box to bump into, the size of the block.

static var _edge_cache := {}     # kind|size|colour|quality -> parts
const EDGES_KEPT := 400          # (the oldest go first: one pulled about in Creative is built anew at every step)
static var _edge_meshes := {}    # name -> Mesh
static var _edge_mats := {}      # name -> Material


# The size a piece of this kind may have (MapData.clean too): only foam and clouds have limits of their own.
static func fit(kind: String, size: Vector3) -> Vector3:
	if kind in CloudBank.KINDS:
		return CloudBank.fit(size)
	if kind == BOOKS:
		return BookRow.fit(size)
	if kind == PrivacyFence.KIND:
		return PrivacyFence.fit(size)
	return FoamBank.fit(size) if kind in FoamBank.LOOKS else size


static func kind_of(p: Dictionary) -> String:
	return KINDS.keys()[clampi(int(p.get("look", 0)), 0, KINDS.size() - 1)] if p.get("type") == "ground" else ""


# Can its run be bent and its ends cut to meet at a corner? (Every edging and border; not the foam and clouds, nor the books.)
static func takes_bend(kind: String) -> bool:
	return kind in EDGINGS and not kind in SOFT and kind != BOOKS


# Has it a front and a back that aren't alike, so that a square corner has to keep it facing the same way round?
static func has_front(kind: String) -> bool:
	return kind in [CurbRun.KIND, PrivacyFence.KIND]


static func is_cloud(p: Dictionary) -> bool:
	return kind_of(p) in CloudBank.KINDS


static func _make_edging(root: Node3D, kind: String, size: Vector3, color: Color, rough := false, bent := [], at := 0.0, wear := 0, variant := 0, later := false) -> Node3D:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	var wall := size if kind != "border_trees" else Vector3(size.x, BorderSolids.under_crowns(size.y), size.z)   # (its crowns are solid as drawn: below)
	shape.size = wall
	cs.shape = shape
	cs.position.y = wall.y / 2.0
	if kind == PrivacyFence.KIND:   # (solid post by post and bay by bay)
		cs.free()
		root.add_child(body)
		if later:
			root.set_meta("privacy", [size, color, variant, bent])
		else:
			PrivacyFence.build(root, body, size, color, variant, bent)
		return root
	var houses: bool = kind in BorderSolids.KINDS   # (solid house by house: border_solids.gd)
	var solid: Array = RunBend.shapes(bent, wall.y, size.z) if not bent.is_empty() and not houses else []
	if takes_bend(kind) and not houses:
		root.set_meta("run", [wall, bent])   # (drape.gd: on hills its solid lies on the land, as it does)
	if solid.is_empty() and not houses:
		body.add_child(cs)
	else:
		cs.free()
		_add_shapes(body, solid)
	root.add_child(body)
	if "hedge" in kind and size.y > HEDGE_STEP:
		body.set_meta("no_step", true)   # (player.gd _try_step_up)
	if kind in SOFT:
		body.collision_layer = 0
		body.collision_mask = 0
		body.set_meta("pick_only", true)
		body.set_meta("soft", true)
	if kind in CloudBank.KINDS:   # (one box and a material of its own: nothing worth keeping)
		root.add_child(CloudBank.make(kind, size, color))
		return root
	var q := _quality()
	var key := "%s|%.3f|%.3f|%.3f|%s|%d" % [kind, size.x, size.y, size.z, color.to_html(false), q] + ("|rough" if rough else "")
	if not bent.is_empty():
		key += "|%s" % str(bent)
	if kind == BOOKS:
		key += "|%.3f" % at
	if not _edge_cache.has(key):
		while _edge_cache.size() >= EDGES_KEPT:
			_edge_cache.erase(_edge_cache.keys()[0])
		_edge_cache[key] = _build_edging(kind, size, color, q, rough, false, at) if bent.is_empty() else RunBend.warp_parts(kind, _build_edging(kind, size, color, q, rough, true), bent)
		if houses:
			BorderSolids.shape(_edge_cache[key], bent)
	_add_parts(root, BorderSolids.fill(root, body, _edge_cache[key]) if houses else (BorderSolids.crowns(body, _edge_cache[key], bent) if kind == "border_trees" else _edge_cache[key]))
	if kind == CurbRun.KIND:
		CurbRun.dress(root, color, wear)
	if kind in SOFT:
		for c in root.get_children():
			c.set_meta("keep_far", true)   # (perf.gd: things can stand in it, so it never fades out before they do)
	return root


static func _vary(base: Color, rng: RandomNumberGenerator, amount: float) -> Color:
	var v := rng.randf_range(1.0 - amount, 1.0 + amount)
	return Color(clampf(base.r * v * rng.randf_range(0.96, 1.04), 0.0, 1.0), clampf(base.g * v, 0.0, 1.0),
			clampf(base.b * v * rng.randf_range(0.94, 1.04), 0.0, 1.0))


static func _add_shapes(to: Node3D, shapes: Array) -> void:
	for s in shapes:
		var cs := CollisionShape3D.new()
		cs.shape = s
		to.add_child(cs)


# `along_x`: it runs along x whichever side is longer (a short length of a curve: run_bend.gd).
static func _build_edging(kind: String, size: Vector3, color: Color, q: int, rough := false, along_x := false, at := 0.0) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%.2f|%.2f|%.2f" % [kind, size.x, size.y, size.z])
	var len := size.x if along_x else maxf(size.x, size.z)      # the run
	var thick := size.z if along_x else minf(size.x, size.z)
	var tall := size.y
	# (built along x, then turned if the block's long side is z)
	var turn := Basis() if along_x or size.x >= size.z else Basis(Vector3.UP, PI / 2.0)
	var base: Color = color
	if color.is_equal_approx(Color.WHITE):
		base = EDGE_COLORS[kind]
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if kind in HEAVEN_BORDERS:   # (Dec 15: heavenly and hellish border pieces, each their own file)
		var heav: Array = load("res://scripts/world_border_heaven.gd").parts(kind, len, tall, thick, base, color.is_equal_approx(Color.WHITE), rng, q, turn, shadow)
		return heav + (load("res://scripts/peepers.gd").hedge_part(len, tall, thick, false, q, turn) if kind == "hedge_tall_blossom" else [])
	if kind in HELL_BORDERS:
		var hell: Array = load("res://scripts/world_border_hell.gd").parts(kind, len, tall, thick, base, color.is_equal_approx(Color.WHITE), rng, q, turn, shadow)
		return hell + (load("res://scripts/peepers.gd").hedge_part(len, tall, thick, true, q, turn) if kind == "hedge_tall_thorn" else [])
	if kind in FoamBank.LOOKS:
		return FoamBank.parts(kind, Vector3(len, tall, thick), color, q, turn)
	if kind == BOOKS:
		return BookRow.parts(len, tall, thick, base, color.is_equal_approx(Color.WHITE), at, q, turn)
	if kind == CurbRun.KIND:
		return CurbRun.parts(len, tall, thick, turn, shadow)
	if kind in HOLY_EDGINGS:
		return load("res://scripts/edgings_holy.gd").parts(kind, len, tall, thick, base, color.is_equal_approx(Color.WHITE), rng, q, turn, shadow)
	if kind in BORDERS:   # (tall hedges and world-border pieces: world_border.gd)
		return load("res://scripts/world_border.gd").parts(kind, len, tall, thick, base, color.is_equal_approx(Color.WHITE), rng, q, turn, shadow, rough)
	var xf := []
	var cols := []
	match kind:
		"edge_rocks":
			# rocks nose to tail, every one its own length, width, height and lie
			var x := -len / 2.0
			while x < len / 2.0 - thick * 0.25:
				var l := maxf(minf(thick * rng.randf_range(0.7, 1.3), len / 2.0 - x), thick * 0.3)
				var w := thick * rng.randf_range(0.72, 1.0)
				var hh := tall * rng.randf_range(0.65, 1.0)
				var b := Basis(Vector3.UP, rng.randf_range(-0.35, 0.35) + (PI if rng.randf() < 0.5 else 0.0)) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
				b = b * Basis.from_scale(Vector3(l / 2.0 * 1.32, hh / 1.3, w / 2.0 * 1.12))
				xf.append(Transform3D(turn * b, turn * Vector3(x + l / 2.0, hh * 0.27, rng.randf_range(-1.0, 1.0) * (thick - w) * 0.5)))
				cols.append(_vary(base, rng, 0.18))
				x += l * 0.9
			out.append([_multi(load("res://scripts/finish2_b16.gd").edge_mesh(_rock(q == 0 or len > 60.0), true), xf, cols), load("res://scripts/finish2_b16.gd").edge_material("rocks"), shadow])   # (a very long run: the lighter stone)
		"edge_fence":
			# pointed pickets a hand high, two rails behind them and a stake every metre or so
			var pitch := 0.085
			var n := maxi(1, int(floor(len / pitch)))
			var th := minf(0.022, thick * 0.3)
			var x0 := -(n - 1) * pitch / 2.0
			for i in n:
				var b := Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03)) * Basis.from_scale(Vector3(0.065, tall * rng.randf_range(0.93, 1.0), th))
				xf.append(Transform3D(turn * b, turn * Vector3(x0 + i * pitch, 0.0, th)))
				cols.append(_vary(base, rng, 0.12))
			out.append([_multi(_picket(), xf, cols), _edge_mat("wood"), shadow])
			var rxf := []
			var rcols := []
			for ry in [0.3, 0.68]:
				rxf.append(Transform3D(turn * Basis.from_scale(Vector3(len, 0.03, th)), turn * Vector3(0.0, tall * float(ry), 0.0)))
				rcols.append(base * 0.82)
			var stakes := maxi(2, int(round(len / 1.1)) + 1)
			for i in stakes:
				var sx := lerpf(-len / 2.0 + 0.04, len / 2.0 - 0.04, float(i) / float(stakes - 1))
				rxf.append(Transform3D(turn * Basis.from_scale(Vector3(0.04, tall * 0.86, 0.035)), turn * Vector3(sx, tall * 0.43, -th * 1.3)))
				rcols.append(base * 0.75)
			out.append([_multi(_unit_box(), rxf, rcols), _edge_mat("wood"), shadow])
		"edge_logs":
			# a log roll: short logs stood side by side, their tops up and down
			var n := maxi(1, int(round(len / clampf(thick * 0.92, 0.05, 0.2))))
			var d := len / n
			for i in n:
				var hh := tall * (0.8 + 0.2 * (0.5 + 0.5 * sin(i * 1.9))) * rng.randf_range(0.94, 1.0)
				var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(d, hh, minf(d, thick)))
				xf.append(Transform3D(turn * b, turn * Vector3(-len / 2.0 + (i + 0.5) * d, 0.0, 0.0)))
				cols.append(_vary(base, rng, 0.12))
			out.append([_multi(_log(), xf, cols), _edge_mat("wood"), shadow])
		"edge_ceramic":
			# glazed tiles with a round top, edge to edge
			var n := maxi(1, int(round(len / 0.2)))
			var tl := len / n
			var th := clampf(thick * 0.38, 0.025, 0.08)
			for i in n:
				var b := Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02)) * Basis.from_scale(Vector3(tl * 0.985, tall * rng.randf_range(0.96, 1.0), th))
				xf.append(Transform3D(turn * b, turn * Vector3(-len / 2.0 + (i + 0.5) * tl, 0.0, 0.0)))
				cols.append(_vary(base, rng, 0.07))
			out.append([_multi(_scallop(), xf, cols), _edge_mat("ceramic"), shadow])
		"edge_brick":
			# bricks leaning on each other at 45 degrees, half buried: a row of teeth
			var bl := 0.2
			var bt := 0.065
			var pitch := bt / sin(PI / 4.0)
			var reach := (bl + bt) * 0.5 * sin(PI / 4.0)   # how far a leaning brick's corners are from its middle
			var n := maxi(1, int(floor((len - reach * 2.0) / pitch)) + 1)
			if along_x:   # (one of several making a bend: its teeth run right up to the joints)
				n = maxi(2, int(round(len / pitch - 0.5)) + 1)
				pitch = len / (n - 0.5)
			var x0 := -(n - 1) * pitch / 2.0
			for i in n:
				var b := Basis(Vector3.BACK, PI / 4.0 + rng.randf_range(-0.03, 0.03)) * Basis.from_scale(Vector3(bl, bt, thick * rng.randf_range(0.95, 1.0)))
				xf.append(Transform3D(turn * b, turn * Vector3(x0 + i * pitch, tall - reach, 0.0)))
				cols.append(_vary(base, rng, 0.16))
			out.append([_multi(_unit_box(), xf, cols), load("res://scripts/finish2_b16.gd").edge_material("brick"), shadow])
		"edge_stone":
			# squared kerb stones, each a different length, a thin joint between
			var x := -len / 2.0
			while x < len / 2.0 - 0.02:
				var l := rng.randf_range(0.22, 0.36)
				if len / 2.0 - (x + l) < 0.12:
					l = len / 2.0 - x
				var b := Basis(Vector3.UP, rng.randf_range(-0.025, 0.025)) * Basis.from_scale(Vector3(maxf(l - 0.008, 0.02), tall * rng.randf_range(0.93, 1.0), thick * rng.randf_range(0.94, 1.0)))
				xf.append(Transform3D(turn * b, turn * Vector3(x + l / 2.0, 0.0, 0.0)))
				cols.append(_vary(base, rng, 0.1))
				x += l
			out.append([_multi(load("res://scripts/finish2_b16.gd").edge_mesh(_kerb()), xf, cols), load("res://scripts/finish2_b16.gd").edge_material("curb"), shadow])
		"edge_hedge":
			# (Ted, Dec 13: a ribbed, lumpy hedge with leafy shoots rooted into it: flora_hedge.gd)
			out.append_array(load("res://scripts/flora_hedge.gd").parts(len, tall, thick, base, rng, q, turn, shadow))
	return out


# One triangle facing along `n` (Godot: clockwise = front), each corner with its own normal and colour.
static func _tri(st: SurfaceTool, p: Array, nrm: Array, col: Array, n: Vector3) -> void:
	var order := [0, 1, 2]
	if ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3)).dot(n) > 0.0:
		order = [0, 2, 1]
	for i in order:
		st.set_normal(nrm[i])
		st.set_color(col[i])
		st.add_vertex(p[i])


# A flat outline (x, y; anticlockwise, bulging nowhere inward) pushed through from z = -0.5 to 0.5. `round_from`:
# the points from there on have smooth sides (a curved top), the rest flat faces.
static func _prism(pts: PackedVector2Array, round_from := 9999, centre := Vector2.ZERO) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := [Color.WHITE, Color.WHITE, Color.WHITE]
	var n := pts.size()
	for side in [1.0, -1.0]:
		var fn := Vector3(0, 0, side)
		for i in range(1, n - 1):
			_tri(st, [Vector3(pts[0].x, pts[0].y, 0.5 * side), Vector3(pts[i].x, pts[i].y, 0.5 * side), Vector3(pts[i + 1].x, pts[i + 1].y, 0.5 * side)],
					[fn, fn, fn], white, fn)
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var e := (b - a).normalized()
		var flat := Vector3(e.y, -e.x, 0.0)
		var na := flat
		var nb := flat
		if i >= round_from and (i + 1) % n >= round_from:
			na = Vector3(a.x - centre.x, a.y - centre.y, 0.0).normalized()
			nb = Vector3(b.x - centre.x, b.y - centre.y, 0.0).normalized()
		var a0 := Vector3(a.x, a.y, 0.5)
		var b0 := Vector3(b.x, b.y, 0.5)
		var a1 := Vector3(a.x, a.y, -0.5)
		var b1 := Vector3(b.x, b.y, -0.5)
		_tri(st, [a0, b0, b1], [na, nb, nb], white, flat)
		_tri(st, [a0, b1, a1], [na, nb, na], white, flat)
	return st.commit()


# A picket: 1 wide, 1 tall with a point, 1 thick, standing on the origin.
static func _picket() -> Mesh:
	if not _edge_meshes.has("picket"):
		_edge_meshes["picket"] = _prism(PackedVector2Array([Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 0.8), Vector2(0, 1), Vector2(-0.5, 0.8)]))
	return _edge_meshes["picket"]


# A tile with a half-round top: 1 wide, 1 tall, 1 thick.
static func _scallop() -> Mesh:
	if not _edge_meshes.has("scallop"):
		var pts := PackedVector2Array([Vector2(-0.5, 0), Vector2(0.5, 0)])
		for i in 11:
			var a := PI * float(i) / 10.0
			pts.append(Vector2(0.5 * cos(a), 0.5 + 0.5 * sin(a)))
		_edge_meshes["scallop"] = _prism(pts, 2, Vector2(0, 0.5))
	return _edge_meshes["scallop"]


static func _unit_box() -> Mesh:
	if not _edge_meshes.has("box"):
		_edge_meshes["box"] = BoxMesh.new()
	return _edge_meshes["box"]


# A kerb stone: 1 x 1 x 1 standing on the origin, its top edges cut off.
static func _kerb() -> Mesh:
	if not _edge_meshes.has("kerb"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var white := [Color.WHITE, Color.WHITE, Color.WHITE]
		var rings := [[0.5, 0.5, 0.0], [0.5, 0.5, 0.8], [0.46, 0.36, 1.0]]   # half x, half z, y
		for r in 2:
			var lo: Array = rings[r]
			var hi: Array = rings[r + 1]
			for c in 4:
				var s0: Vector2 = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][c]
				var s1: Vector2 = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][(c + 1) % 4]
				var a := Vector3(s0.x * lo[0], lo[2], s0.y * lo[1])
				var b := Vector3(s1.x * lo[0], lo[2], s1.y * lo[1])
				var a2 := Vector3(s0.x * hi[0], hi[2], s0.y * hi[1])
				var b2 := Vector3(s1.x * hi[0], hi[2], s1.y * hi[1])
				var fn := (b - a).cross(a2 - a).normalized()
				if fn.dot(Vector3(a.x + b.x, 0.0, a.z + b.z)) < 0.0:
					fn = -fn
				_tri(st, [a, b, b2], [fn, fn, fn], white, fn)
				_tri(st, [a, b2, a2], [fn, fn, fn], white, fn)
		var t: Array = rings[2]
		var up := [Vector3.UP, Vector3.UP, Vector3.UP]
		_tri(st, [Vector3(-t[0], 1, -t[1]), Vector3(t[0], 1, -t[1]), Vector3(t[0], 1, t[1])], up, white, Vector3.UP)
		_tri(st, [Vector3(-t[0], 1, -t[1]), Vector3(t[0], 1, t[1]), Vector3(-t[0], 1, t[1])], up, white, Vector3.UP)
		_edge_meshes["kerb"] = st.commit()
	return _edge_meshes["kerb"]


# A short log stood on end: 1 across, 1 tall. Bark down the side (darker), the sawn top as the colour comes.
static func _log() -> Mesh:
	if not _edge_meshes.has("log"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bark := Color(0.5, 0.42, 0.36)
		var sides := 10
		for i in sides:
			var a0 := TAU * float(i) / sides
			var a1 := TAU * float(i + 1) / sides
			var n0 := Vector3(cos(a0), 0, sin(a0))
			var n1 := Vector3(cos(a1), 0, sin(a1))
			var p0 := n0 * 0.5
			var p1 := n1 * 0.5
			_tri(st, [p0, p1, p1 + Vector3.UP], [n0, n1, n1], [bark, bark, bark], n0 + n1)
			_tri(st, [p0, p1 + Vector3.UP, p0 + Vector3.UP], [n0, n1, n0], [bark, bark, bark], n0 + n1)
			_tri(st, [Vector3.UP, p0 + Vector3.UP, p1 + Vector3.UP], [Vector3.UP, Vector3.UP, Vector3.UP],
					[Color(0.8, 0.76, 0.7), Color.WHITE, Color.WHITE], Vector3.UP)
			# (Dec 10, "the underside is see-through": the log was open at its foot, so from below, or anywhere the
			# edging stands off the ground, you looked up through it into the backs of its bark and top. Capped: a
			# sawn end, in the bark's shade)
			_tri(st, [Vector3.ZERO, p0, p1], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], [bark * 0.8, bark * 0.8, bark * 0.8], Vector3.DOWN)
		_edge_meshes["log"] = st.commit()
	return _edge_meshes["log"]


# A low clipped hedge `len` long: a rounded ridge the plant shader makes lumpy and leafy.
static func _hedge(len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator) -> ArrayMesh:
	var prof := [Vector2(-0.5, 0.0), Vector2(-0.5, 0.78), Vector2(-0.4, 0.96), Vector2(0.0, 1.0), Vector2(0.4, 0.96), Vector2(0.5, 0.78), Vector2(0.5, 0.0)]
	var rings := maxi(2, int(ceil(len / 0.12)) + 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pos := []
	var nrm := []
	var col := []
	for r in rings:
		var x := -len / 2.0 + len * float(r) / float(rings - 1)
		var shade := rng.randf_range(0.82, 1.12)
		var end := -1.0 if r == 0 else (1.0 if r == rings - 1 else 0.0)
		for k in prof.size():
			var pt: Vector2 = prof[k]
			pos.append(Vector3(x, pt.y * tall, pt.x * thick))
			nrm.append(Vector3(end * 0.8, pt.y - 0.45, pt.x * 1.4).normalized())
			var v := shade * rng.randf_range(0.9, 1.1)
			col.append(Color(clampf(base.r * v, 0.0, 1.0), clampf(base.g * v, 0.0, 1.0), clampf(base.b * v, 0.0, 1.0)))
	var np := prof.size()
	for r in rings - 1:
		for k in np - 1:
			var a := r * np + k
			var b := a + 1
			var c := a + np
			var d := c + 1
			var out_n: Vector3 = (nrm[a] as Vector3) + (nrm[d] as Vector3)
			_tri(st, [pos[a], pos[b], pos[d]], [nrm[a], nrm[b], nrm[d]], [col[a], col[b], col[d]], out_n)
			_tri(st, [pos[a], pos[d], pos[c]], [nrm[a], nrm[d], nrm[c]], [col[a], col[d], col[c]], out_n)
	for r in [0, rings - 1]:   # the two ends
		var en := Vector3(-1 if r == 0 else 1, 0, 0)
		for k in range(1, np - 1):
			var a: int = r * np
			_tri(st, [pos[a], pos[a + k], pos[a + k + 1]], [nrm[a], nrm[a + k], nrm[a + k + 1]], [col[a], col[a + k], col[a + k + 1]], en)
	return st.commit()


static func _edge_mat(name: String) -> Material:
	if _edge_mats.has(name):
		return _edge_mats[name]
	if name == "hedge":
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(PLANT_SHADER)
		var hm := ShaderMaterial.new()
		hm.shader = sh
		hm.set_shader_parameter("lumpy", 0.014)   # (metres here: the hedge is built at full size)
		_edge_mats[name] = hm
		return hm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	match name:
		"wood":
			Surfaces.apply(m, "wood")
		"brick":
			Surfaces.apply(m, "stone")
		"stone_long":   # (kerb stones built at their real size, not stretched from a unit block: run_bend.gd)
			Surfaces.apply(m, "stone")
			m.uv1_scale *= 2.5
		"ceramic":
			Surfaces.apply(m, "glossy")
			m.roughness = 0.16
			m.metallic_specular = 0.7
			m.clearcoat_enabled = true
			m.clearcoat = 0.7
			m.clearcoat_roughness = 0.1
	_edge_mats[name] = m
	return m


# ---- shared meshes ----

# A chunky faceted pebble about 2 units across (scaled per instance). `small`: the same with half the facets, for
# the clods, pebbles and gravel no bigger than a fist that get scattered by the hundred (Nov 27 audit: a dirt
# block was 7,800 triangles of them).
static var _pebble_mesh: ArrayMesh


static func _rock(small := false) -> ArrayMesh:
	if small and _pebble_mesh != null:
		return _pebble_mesh
	if not small and _rock_mesh != null:
		return _rock_mesh
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 6 if small else 8
	sm.rings = 3 if small else 5
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v := verts[i]
		var k := Vector3i(roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0))
		var hsh := hash(k)
		var j := 0.82 + float(hsh % 1000) / 1000.0 * 0.3
		v *= j
		v.y = maxf(v.y, -0.35)      # flat bottom
		verts[i] = v
	arr[Mesh.ARRAY_VERTEX] = verts
	var tmp := ArrayMesh.new()
	tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(tmp, 0)
	st.deindex()
	st.generate_normals()     # flat facets
	if small:
		_pebble_mesh = st.commit()
		return _pebble_mesh
	_rock_mesh = st.commit()
	return _rock_mesh


static var _bush_mesh: SphereMesh
static var _head_mesh: SphereMesh


static func _bush() -> SphereMesh:
	if _bush_mesh == null:
		_bush_mesh = SphereMesh.new()
		_bush_mesh.radius = 1.0
		_bush_mesh.height = 2.0
		_bush_mesh.radial_segments = 14
		_bush_mesh.rings = 8
	return _bush_mesh


static func _head() -> SphereMesh:
	if _head_mesh == null:
		_head_mesh = SphereMesh.new()
		_head_mesh.radius = 1.0
		_head_mesh.height = 2.0
		_head_mesh.radial_segments = 6
		_head_mesh.rings = 3
	return _head_mesh


# ---- shared materials ----

static func _tufts_mat() -> ShaderMaterial:
	if _tuft_mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(NatureLook.TUFT_SHADER)
		_tuft_mat = ShaderMaterial.new()
		_tuft_mat.shader = sh
		_tuft_mat.set_shader_parameter("base_col", Color(0.36, 0.6, 0.2))
	return _tuft_mat


static func _plants_mat() -> ShaderMaterial:
	if _plant_mat == null:
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(PLANT_SHADER)
		_plant_mat = ShaderMaterial.new()
		_plant_mat.shader = sh
	return _plant_mat


static func _flowers_mat() -> StandardMaterial3D:
	if _flower_mat == null:
		_flower_mat = StandardMaterial3D.new()
		_flower_mat.vertex_color_use_as_albedo = true
		_flower_mat.vertex_color_is_srgb = true
		_flower_mat.roughness = 0.6
		_flower_mat.emission_enabled = true
		_flower_mat.emission = Color(0.08, 0.06, 0.06)
	return _flower_mat


static func _stones_mat() -> StandardMaterial3D:
	if _stone_mat == null:
		_stone_mat = StandardMaterial3D.new()
		_stone_mat.vertex_color_use_as_albedo = true
		_stone_mat.vertex_color_is_srgb = true
		Surfaces.apply(_stone_mat, "stone")
	return _stone_mat


static func _clods_mat() -> StandardMaterial3D:
	if _clod_mat == null:
		_clod_mat = StandardMaterial3D.new()
		_clod_mat.vertex_color_use_as_albedo = true
		_clod_mat.vertex_color_is_srgb = true
		Surfaces.apply(_clod_mat, "ground")
	return _clod_mat


static func _timber_mat() -> StandardMaterial3D:
	if _wood_mat == null:
		_wood_mat = StandardMaterial3D.new()
		_wood_mat.albedo_color = Color(0.5, 0.33, 0.2)
		Surfaces.apply(_wood_mat, "wood")
	return _wood_mat


# Where random props keep off a world-border piece (main._random_spot), [[Vector2 centre, radius], ...]; [] for
# anything else. (A tall hedge or wall is one box: a prop dropped at its foot would stand inside it.)
static func border_keep_clear(p: Dictionary) -> Array:
	var keys := KINDS.keys()
	var kind: String = keys[clampi(int(p.get("look", 0)), 0, keys.size() - 1)]
	if not kind in BORDERS and kind != PrivacyFence.KIND and kind != "edge_hedge":
		return []
	if RunBend.bends(p):
		var MD = load("res://scripts/map_data.gd")
		return RunBend.keep_clear(p, Transform3D(Basis.from_euler(MD.rot_rad(p)), MD.vec(p["pos"])))
	var a: Array = p.get("size", [4.0, 0.3, 4.0])
	var r: Array = p.get("rot", [0, 0, 0])
	var pos: Array = p.get("pos", [0, 0, 0])
	return load("res://scripts/world_border.gd").keep_clear(Vector3(float(a[0]), float(a[1]), float(a[2])), Vector3(float(pos[0]), float(pos[1]), float(pos[2])),
			Vector3(deg_to_rad(float(r[0])), deg_to_rad(float(r[1])), deg_to_rad(float(r[2]))))
