# The slow parts of map pieces, kept on disk once made (Dec 20: the freezes behind the loading screen, and a guest standing
# still while the host's map was built).
#
# Nearly every building, model and ground piece is made in code, and its script keeps what it made (meshes, collision
# shapes) in a static dictionary for the rest of the run: the first rubble heap takes 3 s, the second none. Here those
# dictionaries' new entries go to user://map_cache after a piece is made, and are put back before that piece is made in
# a later run. The scripts themselves know nothing of it and still put the piece together, materials and all, exactly as
# for a second copy; an entry that isn't there, can't be kept or can't be read is simply made as before.
#
#   var node := MapCache.piece(p, func(): return ...make it...)       (main._piece_node: every map piece goes through it)
#
# A file is one piece as the map asks for it (kind, look, size, colour...; not where it stands). Its name hashes that,
# the graphics settings the scripts look at, and `version()`: the scripts' own sources when run from source, the game file
# itself in a released game, so an update starts over. It ends with a checksum: a damaged or half-written file is
# dropped. Meshes are kept as the engine holds them (ArrayMesh "_surfaces"), so they come back bit for bit;
# tests/test_map_same.gd compares maps built fresh, on the worker and from disk, part by part.
# cache_guard.gd trims the folder (unused 30 days, over 256 MB).
extends RefCounted

const Graphics = preload("res://scripts/graphics.gd")
const Models = preload("res://scripts/models.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const MultiFill = preload("res://scripts/multi_fill.gd")
const PieceCopies = preload("res://scripts/piece_copies.gd")

const FORMAT := 4
const SLOW_MS := 8.0          # a piece made quicker than this isn't worth a file

# The dictionaries: script (without folder and .gd) -> its static vars. Only ones whose key says all
# that decides the value, and whose making leaves nothing else behind (models._cores does:
# town_buildings.gd `mark`; so does flora.gd: where the sunflowers' heads turn).
const STORES := {
	"refined_models": ["_cache"],
	"hollow_buildings": ["_cache"],
	"models": ["_faces", "_shapes", "_stair_cache"],
	"tavern": ["_cache"], "log_lodge": ["_cache"],
	"ground_block": ["_edge_cache", "_extras", "_meshes", "_shaped", "_sieved"],
	"privacy_fence": ["_cache"],
	"holy_houses": ["_meshes", "_slumped", "_thatch", "_orn", "_panes", "_liners"],
	"perf": ["_split_cache"],
	"trees": ["_cache"],
	"bakery": ["_cache"],
	"music_store": ["_cache"],
	"den_skull": ["_cache"],
	"disco": ["_cache", "_painted"],
	"carousel": ["_figures"],
	"classic_props": ["_cache"],
	"lost_pieces": ["_cache"],                   # kind, look, size
	"lost_props": ["_cache"],                    # the prop's name
	"crooked_crypt": ["_cache", "_skull_cache", "_fine_cache"],
	"chapel_dress": ["_cache"],
	# (Dec 25, all that Battleground and its props make. tests/test_map_same.gd builds each twice, fresh and from disk, and looks
	# at every script's dictionaries for something left out.)
	"drape": ["_laid"],                          # the piece, its place, the land, the graphics settings
	"bone_bridge": ["_cache", "_sizes"],         # kind, look, low; kind
	"bookshelves": ["_built"],
	"curbs": ["_cache"],
	"demon_den": ["_cache"],
	"edgings_holy": ["_meshes"],
	"evil_flora": ["_BONES"],                    # kind: what a tree is solid along, noted as its mesh is built (so both or none)
	"fine_kit": ["_built"],
	"finish2_b12": ["_made"],
	"finish2_b12s": ["_cache"],
	"finish2_b14": ["_tavern", "_cloister", "_crypt"],   # look
	"finish2_b16": ["_edge_meshes", "_heads"],
	"finish2_b19_cloud": ["_cache"],
	"finish_street": ["_posts"],
	"big_wheel": ["_made"], "conveyor_belt": ["_made"],   # look, how wide; look and its measures
	"flame_fx": ["_meshes"],
	"flora": ["_cache"],
	"flora_graves": ["_meshes"],

	"gallows_stocks": ["_built", "_sizes"],
	"graveyard_bones": ["_made"],
	"graveyard_small": ["_meshes"],
	"graveyard_stone": ["_made"],
	"holy_houses/cottage": ["_meshes"],
	"holy_houses/market": ["_cache"],
	"holy_houses/well": ["_ropes"],
	"holy_lights": ["_built"],
	"house_cottage": ["_cache", "_straws"],
	"lanterns": ["_cache"],
	"map_fx": ["_meshes"],
	"peepers": ["_meshes"],
	"potting": ["_meshes"],
	"refined_village_c": ["_cache"],
	"roof_solids": ["_shapes"],
	"tree_crowns": ["_made"],                    # a hash of the leaf clumps
	"tree_of_life": ["_cache"],
	"world_border": ["_meshes"], "world_border_hell": ["_meshes"],
	# (Dec 26: the map Do Not Touch)
	"museum_pieces": ["_cache"],                 # kind, look, size
	"funfair_pieces": ["_built"],                # kind, look, a canvas wall's length and height
	"well_done_pieces": ["_cache"],              # the same (not its neon sign, which holds materials of its own)
	"office_pieces": ["_cache"],                 # kind, look, size
	"halo_works_pieces": ["_cache"],             # kind, look, size
	"choir_pieces": ["_cache"], "choir_props": ["_cache"],   # (Dec 26: the map Choir Practice) the same; what it is
	# (Dec 26: the other maps that come with the game, their big houses and shops first. "look": the key is the look alone; the detail,
	# where a script asks for it, is in the file's name.)
	"beach_bar": ["_built"],                     # look
	"beach_pieces": ["_built"],                  # kind, look
	"butcher_shop": ["_cache"],                  # look
	"cascade": ["_built"], "marble_garden": ["_built"], "glory_dome": ["_built"], "cloud_houses": ["_built"],   # kind, look
	"cloister": ["_cache", "_tuft_cache"],       # look, low (with the weeds and the ivy it draws); look, detail
	"computer_shop": ["_cache"],                 # look
	"darkhouse": ["_cache"], "lighthouse": ["_cache"],   # look
	"day_care_pieces": ["_built", "_solids"],    # kind, look
	"demon_store": ["_cache"],                   # look, low
	"everything_must_go_pieces": ["_built"],     # kind, look, low
	"finish2_b9": ["_cache"],                    # building, look
	"finish2_b10": ["_skies"],                   # building, look: taken out of its dressing as that is built (so both or none)
	"finish2_b13": ["_built"],                   # what it is
	"finish2_b15": ["_cottage", "_town", "_barn"],   # which mesh; look
	"finish2_b19_weather": ["_cache"],           # look
	"finish_home": ["_woven"],                   # rug, style
	"firepit": ["_cache"], "hoops": ["_cache"],  # kind, look
	"graveyard_props": ["_cache", "sleeper"],    # what it is; the coffin's skeleton bone by bone, noted as he is built (so both or none): without
	                                             # it he lies there and never gets up to dance (coffin_dance.gd)
	"acre_shapes": ["_made"], "hooks": ["_cache"],   # what it is
	"awning_piano": ["_mats"],                   # a key's size, rounding, color, black or white (the materials in there are asked for by name)
	"light_solids": ["_light"],                  # the corners of the solid it stands in for
	"halo_cafe": ["_cache"], "laundromat": ["_cache"],   # look
	"hell_gate": ["_built"], "wayside_shrine": ["_built"], "pearly_checkpoint": ["_built"],   # look
	"holy_houses/townhouse": ["_meshes"],        # which mesh of the walk-in's, look
	"house_barn": ["_cache"],                    # look
	"house_shop": ["_cache", "_stands", "_signs"],   # look; one; look and words
	"house_townhouse": ["_cache", "_fires"],     # look, and whether it is shut; one
	"neon_signs": ["_drawn"],                    # kind, look: its materials are made of it at every start
	"outhouse": ["_cache"],                      # which one, look
	"pawn_shop": ["_cache"],                     # look, low
	"playground": ["_cache"], "power_triggers": ["_cache"], "rides": ["_built"],   # kind, look
	"resort_hotel": ["_built"], "resort_hotel_pool": ["_parts"],   # look; part, look, size
	"shrine": ["_horn_cache"],                   # side, detail
	"swing_oak": ["_cache"],                     # one; look
	"town_buildings": ["_meshes"],               # letter
	"town_fronts": ["_doors", "_signs", "_poster_meshes", "_glyph_cache"],   # all they are drawn from, in words
	"town_windows": ["_meshes"],                 # the same
	"tree_lights": ["_cache"],                   # tree or building, size (the tree itself is the one that asked first, kept or not)
	"undercroft_pieces": ["_built", "_solids"],  # kind, look; kind
	"vehicles": ["_plate_spots"],                # the vehicle, noted as it is built (so both or none)
	"volley_net": ["_cache"], "net_courts": ["_cache"],   # kind, look, size
	"waterfall": ["_cache", "_foam"],            # look; look, detail
	"winter_pieces": ["_built"],                 # what it is
	"world_border_heaven": ["_meshes"],          # one
	# the props
	"bakery_props": ["_cache"],
	"classic_look": ["_cache"],
	"electronics_props": ["_built"],             # the prop's name (its parts, and what its screen shows: two numbers)
	"extra_props": ["_cache"],
	"keepsake_props": ["_cache"],
	"paintings": ["_canvas_meshes"],
	"medieval_props": ["_cache"], "pool_props": ["_cache"], "potion_props": ["_cache"], "town_props": ["_cache"], "clock_props": ["_cache"], "office_props": ["_cache"], "toy_props": ["_cache"], "household_props": ["_cache"], "propane_prop": ["_cache"], "coffee_props_kit": ["_cache"], "boat_props": ["_cache"],   # the prop's name
	"penguin_prop": ["_meshes"],
	"sundry_props": ["_cache"],
	"tool_props": ["_cache"],
	"tropical_fruit": ["_cache"],
	"winter_props": ["_cache"],
	"yard_props": ["_cache"],
	"beach_props": ["_cache"], "sports_props": ["_cache"], "sandbox_props": ["_cache"], "sandcastle": ["_made"],   # the prop's name
}
# Of these only what the key starts with:
#   refined_models: many scripts keep things there; these are the ones looked at. (home_, fb_, fl_: finish_home.gd, finish_banners.gd,
#     finish_land.gd; v_, plate|: vehicles.gd, which notes where the plates go as it builds: _plate_spots, kept with it.)
#   refined_village_c: what the hills write in their survey as they build, only that build reads.
const ONLY := {
	"refined_models": ["village_a:", "vb_", "s_", "m_", "d_", "f_", "k_", "watertower_", "home_", "fb_", "fl_",
			"t_", "g_", "arm_", "arrow_", "band_", "city_box_", "city_trash_", "tent_", "v_", "plate|"],
	"refined_village_c": ["bounds_", "lily_"],
}
# Of these not what it starts with:
#   the ruin's walls settle where its heap of stones lies, for its dressing and its other looks too (ruin_house.gd `heap`): kept alone,
#     the stones drawn weren't the ones you bump into;
#   the sunflowers note where their heads turn as they are built (flora_garden.gd `sun_necks`).
const NOT := {
	"hollow_buildings": ["ruin_"],
	"flora": ["flowers_sunflowers"],
}
# Materials are never kept: an entry that holds one keeps its name, and the script is asked for it: [script, var, function], and
# where the name in its dictionary isn't what the function is given, how the one is read from the other (_args), and the function's
# script where it is another's. (Every material in the dictionary that `how` lets through must come from that function alone, or the
# next run asks for one it can't make.)
const MATERIALS := [
	["house_kit", "_dmats", "dmat"],
	["refined_village_a", "_mats", "_mat"],
	["ground_block", "_edge_mats", "_edge_mat"],
	["holy_houses", "_mats", "_mat"],
	["holy_houses/lantern_kit", "_mats", "material"],
	["evil_flora", "_mats", "material"],
	["foam_bank", "_mats", "material"],
	["border_cottages", "_mats", "material"],
	["border_rough", "_mats", "material"],
	["privacy_fence", "_mats", "material"],
	["finish2_b16", "_edges", "edge_material"],
	["flame_fx", "_mats", "material"],
	["fine_kit", "_mats", "material"],
	["hollow_buildings", "_mats", "_mat", "twice"],
	["music_store", "_mats", "material", "twice"],
	["house_kit", "_mats", "material", "twice"],
	["finish2_b17", "_mats", "material"],
	["finish2_b18", "_mats", "material"],
	["finish2_b14", "_mats", "material"],
	["finish_home", "_mats", "material"],
	["den_crest", "_mats", "material", "low"],
	["bone_bridge", "_mats", "lava_material", "lava"],
	["chapel_dress", "_mats", "material", "low"],
	["demon_den", "_mats", "part_material", "part low"],
	["bakery", "_mats", "_mat"],
	["music_store", "_mats", "_mat", "with kglass"], ["music_store", "_mats", "door_paint", "after door_paint_"],
	["music_store_parts", "_mats", "mat"],
	["butcher_shop", "_mats", "material"], ["laundromat", "_mats", "material"], ["halo_cafe", "_mats", "material"],
	["computer_shop", "_mats", "material"], ["pawn_shop", "_mats", "material"],
	["demon_store", "_mats", "_material", "low"],
	["finish_switches", "_mats", "material"],
	["finish2_b9", "_mats", "material", "but low"],
	["finish2_b10", "_mats", "material"], ["finish2_b13", "_mats", "material"], ["finish2_b15", "_mats", "material"],
	["finish2_b12", "_mats", "material", "in MODES"],
	["finish2_b12", "_mats", "cloud_material", "in CLOUD_MODES"],
	["finish2_b11", "_mats", "material"], ["finish2_b12s", "_mats", "material"], ["finish_street", "_mats", "material"],
	["finish2_b19_built", "_cache", "wood", "after wood_"],
	["finish2_b19_built", "_cache", "hall_mat", "with h_"],
	["firepit", "_mats", "material"],
	["hell_gate", "_mats", "material", "look 3"],
	["cloud_houses", "_mats", "material"], ["pearly_checkpoint", "_mats", "material"],
	["cloister", "_gmats", "_garden", "twice"],
	["cascade", "_mats", "material"], ["glory_dome_shaders", "_mats", "material"],
	["beach_pieces_shaders", "_mats", "material"], ["office_shaders", "_mats", "material"],
	["beach_bar_shaders", "_mats", "material", "after bar", "beach_bar_build"],
	["resort_hotel_shaders", "_mats", "material", "after hotel", "resort_hotel_build"],
	["resort_hotel_shaders", "_mats", "_tiles_mat", "after pool", "resort_hotel_pool"],
	["graveyard_small", "_mats", "material"], ["merch_display", "_mats", "material", "low"],
	["volley_net", "_mats", "material"],
	["waterfall", "_mats", "_water_mat", "list"],
	["lighthouse", "_mats", "material", "a look"],
	["darkhouse", "_mats", "material", "a look"],
	["town_fronts", "_mats", "_mat"],
	["playground", "_mats", "mat", "white"], ["fountains", "_mats", "mat", "white"],
	["holy_lights", "_mats", "material"],
	["sandbox_props", "_mats", "material"],
	["awning_piano", "_mats", "material"],
]
# ...or there is one of it, and a function that gives it (and what that is given).
const ONE_MATERIAL := [["den_graffiti", "material"], ["ground_block", "_tufts_mat"], ["ground_block", "_plants_mat"], ["ground_block", "_flowers_mat"],
	["ground_block", "_stones_mat"], ["ground_block", "_clods_mat"], ["ground_block", "_timber_mat"], ["flora", "material"], ["edgings_holy", "material"], ["flora_meadow", "_tuft_mat"], ["trees", "_birch_bark"],
	["world_border", "material"], ["world_border_heaven", "material"], ["world_border_hell", "material"], ["cobweb", "material"], ["curbs", "mat"], ["peepers", "material"], ["finish2_b12", "thatch"],
	["finish2_b16", "material", "n_rock"], ["beach_bar_shaders", "glass"], ["world_border_heaven", "blossom_material"],
	["classic_props", "_snow_mat"], ["refined_timber", "material"], ["music_store", "_mat", "neon"], ["music_store", "_mat", "neon2"], ["music_store", "_mat", "bulb"], ["music_store_parts", "mat", "jewel"],
	["flora_graves", "material"], ["yard_sale_pen", "nylon_material"], ["resort_hotel_shaders", "water"], ["resort_hotel_shaders", "lava"],
	["waterfall", "_rock_mat", 0], ["waterfall", "_rock_mat", 1], ["waterfall", "_rock_mat", 2], ["waterfall", "_rock_mat", 3]]
# ...or its script noted how it came by it: another's material with something changed. (Its `recipes`: material -> [function, what it was given])
const NOTED := ["holy_houses", "holy_houses/cottage"]

static var enabled := DisplayServer.get_name() != "headless" and not ("-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args())
static var dir := "user://map_cache/"
static var hits := 0          # (this run) pieces put back from disk...
static var misses := 0        # ...and written to it, by this game or by a copy of it
static var why := {}          # what couldn't be kept: "script._var: reason" -> how many
static var _tried := {}       # piece key -> true: read (or found missing) this run
static var _took := {}        # short name -> what making the piece took, msec (this run, or the one that kept it)
static var _version := ""
static var _scripts := {}
static var _long: RegEx


# `land`: the map's hills (its "terrain"), which bend its ground pieces.
static func piece(p: Dictionary, make: Callable, land := {}) -> Variant:
	if not enabled:
		return make.call()
	var k := key(p, land)
	if _tried.has(k):
		return make.call()
	_tried[k] = true
	var was := _sizes()
	var known := _read(k)
	var had := _sizes()
	var t := Time.get_ticks_usec()
	var node = make.call()
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	if ms >= SLOW_MS and _more(had, known):
		_keep(k, was, maxf(ms, _took.get(short(k), 0.0)))   # (what was read is kept with what was missing, Dec 25: the file used to hold the
		                                                    # new alone, and the rest was made again next time)
	if not _took.has(short(k)):
		_took[short(k)] = snappedf(ms, 0.1) if ms >= SLOW_MS else 0.0   # (or the note would be another text at every start)
	return node


# A piece's name in every build (its file's is another in each).
static func short(k: String) -> String:
	return k.sha1_text().left(12)


# What the piece is, wherever it stands; a ground piece on hills with where it stands and the hills themselves (drape.gd).
static func key(p: Dictionary, land := {}) -> String:
	var q := p.duplicate()
	for n in ["id", "group", "power", "by"]:
		q.erase(n)
	if land.is_empty() or p.get("type", "") != "ground":
		q.erase("pos")
		q.erase("rot")
	else:
		q["land"] = _land(land)
	return JSON.stringify([q, Graphics.quality, Models.smooth_on, Models.grime_on, Models.festive], "", true)


static var _land_of := {}     # the hills last asked about...
static var _land_is := ""     # ...as a short name

static func _land(t: Dictionary) -> String:
	if not is_same(t, _land_of) or _land_is == "":
		_land_is = JSON.stringify([t.get("h", ""), t.get("n", 0), t.get("step", 0)]).sha1_text()
		_land_of = t
	return _land_is


static func version() -> String:
	if _version == "":
		var all := PackedStringArray([str(FORMAT), Engine.get_version_info()["string"]])
		if OS.has_feature("template"):
			all.append(PieceCopies.build())
		else:
			_sources("res://scripts", all)
		_version = "\n".join(all).sha1_text()
	return _version


static func _sources(d: String, into: PackedStringArray) -> void:
	for n in DirAccess.get_files_at(d):
		if n.ends_with(".gd"):
			into.append(n + FileAccess.get_md5(d.path_join(n)))
	for n in DirAccess.get_directories_at(d):
		if not n in ["tall", "sara", "auras"]:   # (characters)
			_sources(d.path_join(n), into)


static func _path(k: String) -> String:
	return dir + (_brought_name(k) if baking else (version() + k).sha1_text() + ".piece")


# The pieces that come with the game (tools/make_piece_files.gd): those of every built-in map and every prop, made from the very sources of the
# release, so a new player (or anybody after an update) needn't make them. Their names say nothing of the build: the build that brings them is
# the one that made them. What isn't among them (a map of somebody's own, other graphics settings) is made here and kept, as ever.
const BROUGHT := "res://assets/pieces/"
static var brought := BROUGHT   # (a test has its own)
static var baking := false      # (the release tool: what is made is written under those names)

static func _brought_name(k: String) -> String:
	return ("%d %s" % [FORMAT, k]).sha1_text() + ".piece"


# Where a piece's file is: this PC's own first, then the one that came with the game. Neither there: where this PC's own would be.
static func find(k: String) -> String:
	var own := _path(k)
	if baking or FileAccess.file_exists(own):
		return own
	var came := brought + _brought_name(k)
	return came if FileAccess.file_exists(came) else own


static func _script(n: String) -> GDScript:
	if not _scripts.has(n):
		_scripts[n] = load("res://scripts/%s.gd" % n)
	return _scripts[n]


# Has anything read this script yet? (One no piece asked for has nothing to keep, and reading them all takes a second.)
static func _there(n: String) -> bool:
	return _scripts.has(n) or ResourceLoader.has_cached("res://scripts/%s.gd" % n)


static func _sizes() -> Dictionary:
	var out := {}
	for n: String in STORES:
		if _there(n):
			for v: String in STORES[n]:
				out[n + "." + v] = (_script(n).get(v) as Dictionary).size()
	return out


# Is there anything new since `had` that may be worth a file, other than what the file says can't be kept (`known`)? (Dec 25: 21 of
# Battleground's files were written again at every start for things that could never go in them.)
static func _more(had: Dictionary, known: Dictionary) -> bool:
	for n: String in STORES:
		if not _there(n):
			continue
		for v: String in STORES[n]:
			var d: Dictionary = _script(n).get(v)
			var from: int = had.get(n + "." + v, 0)
			if d.size() > from:
				for x in d.keys().slice(from):
					if _wanted(n, x, d[x]) and not known.has(_name(n, v, x)):
						return true
	return false


static func _wanted(n: String, x, val) -> bool:
	if val == null or val is Material or val is Shader:   # (asked for by name, never kept)
		return false
	return not (ONLY.has(n) and not ONLY[n].any(func(s): return str(x).begins_with(s))
			or NOT.has(n) and NOT[n].any(func(s): return str(x).begins_with(s)))


# An entry's name in any run (a mesh's instance id is another in the next, and so is that of a mesh that is gone).
static func _name(n: String, v: String, x) -> String:
	var about := _id_in(x)
	if about.size() == 1:
		if _long == null:
			_long = RegEx.create_from_string("-?\\d{16,}")
		return "%s.%s %s" % [n, v, _long.sub(str(x), "?", true)]
	return "%s.%s %s" % [n, v, x if about.is_empty() else "%s#%s" % ["" if about[1] == null else about[1], "" if about[2] == null else about[2]]]


# ---------------- writing ----------------

static func _keep(k: String, was: Dictionary, ms: float) -> void:
	if MultiFill.lost:
		return
	var w := {"res": [], "ids": {}, "no": {}, "on": {}}
	var entries := []
	for n: String in STORES:
		if not _there(n):
			continue
		for v: String in STORES[n]:
			var d: Dictionary = _script(n).get(v)
			var from: int = was.get(n + "." + v, 0)
			if d.size() <= from:
				continue
			for x in d.keys().slice(from):
				if not _entry(n, v, x, d, w, entries) and _wanted(n, x, d[x]):
					w["no"][_name(n, v, x)] = true
	if entries.is_empty() and w["no"].is_empty() or w.has("lost"):
		return
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
		return
	var body := var_to_bytes([entries, w["res"], w["no"], ms])
	var packed := body.compress(FileAccess.COMPRESSION_ZSTD)
	var p := _path(k)
	var tmp := p + ".part%d" % OS.get_process_id()
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_64(body.size())
	f.store_64(packed.size())
	f.store_buffer(packed)
	f.store_buffer(_sum(packed))
	var ok := f.get_error() == OK
	f.close()
	if ok and DirAccess.rename_absolute(tmp, p) == OK:
		misses += 1
	else:
		DirAccess.remove_absolute(tmp)


static func _sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish()


static func _entry(n: String, v: String, x, d: Dictionary, w: Dictionary, entries: Array) -> bool:
	for e in entries:
		if e[0] == n and e[1] == v and typeof(e[3]) == typeof(x) and e[3] == x:
			return true
	if not _wanted(n, x, d[x]):
		return false
	var me := "%s.%s %s" % [n, v, x]
	if w["on"].has(me):   # (being kept just now: something in it asked for its own mesh)
		return false
	w["on"][me] = true
	var ok := _entry_of(n, v, x, d, w, entries)
	w["on"].erase(me)
	return ok


static func _entry_of(n: String, v: String, x, d: Dictionary, w: Dictionary, entries: Array) -> bool:
	# (a key that is a mesh's instance id, alone or in a string, means nothing in another run: it is kept as "that mesh")
	var about := _id_in(x)
	var kk = x
	if not about.is_empty():
		var id: int = about[0]
		var at := _where(instance_from_id(id), w) if id != 0 else []
		if at.is_empty() or not _entry(at[0], at[1], at[2], _script(at[0]).get(at[1]), w, entries) or not w["ids"].has(id):
			_no(n, v, "about a mesh kept nowhere")
			return false
		kk = {"@id": w["ids"][id], "front": about[1], "rest": about[2]}
	_shared(d[x], w, entries)
	var had: int = w["res"].size()
	var val = _enc(d[x], w)
	if val is Dictionary and val.has("@no"):
		w["res"].resize(had)
		for i in w["ids"].keys():
			if w["ids"][i] >= had:
				w["ids"].erase(i)
		_no(n, v, val["@no"])
		return false
	entries.append([n, v, kk, x, val])
	return true


# What a MultiMesh draws may belong to another entry (a tuft, a bush: one for the whole map). That entry comes along, or every
# file would bring a tuft of its own.
static func _shared(v, w: Dictionary, entries: Array) -> void:
	if v is MultiMesh:
		if v.mesh is ArrayMesh and not w["ids"].has(v.mesh.get_instance_id()):
			var at := _where(v.mesh, w)
			if not at.is_empty():
				_entry(at[0], at[1], at[2], _script(at[0]).get(at[1]), w, entries)
	elif v is Array or v is Dictionary:
		for x in (v if v is Array else v.values()):
			if x is MultiMesh or x is Array or x is Dictionary:
				_shared(x, w, entries)


static func _no(n: String, v: String, because) -> void:
	var s := "%s.%s: %s" % [n, v, because]
	why[s] = why.get(s, 0) + 1


# The mesh a key is about: [its instance id, what the key says before it, and after it (null: the key is the id itself)]. [] when it
# is about none, [0] when it can't be told: a number as long as an id that is nobody's, or two of them.
static func _id_in(x) -> Array:
	if x is int:
		return [] if absi(x) < 1000000000000000 else ([x, null, null] if is_instance_id_valid(x) else [0])
	if not x is String or x.length() < 16 or x[0] == "[":   # ("[": a piece told whole, by key() above: its cells and its place are long numbers too)
		return []
	var out := []
	var i := 0
	while i < x.length():
		var from := i
		while i < x.length() and x[i] >= "0" and x[i] <= "9":
			i += 1
		if i - from >= 16 and not (from > 0 and x[from - 1] in ".abcdef") and not (i < x.length() and x[i] in ".abcdef"):   # (no decimals, no hashes)
			if from > 0 and x[from - 1] == "-":
				from -= 1
			var id: int = x.substr(from, i - from).to_int()
			if not out.is_empty() or not is_instance_id_valid(id):
				return [0]
			out = [id, x.left(from), x.substr(i)]
		i += 1
	return out


# The kept dictionary entry that holds this mesh, other than one being kept just now: [script, var, key], or [].
static func _where(o: Object, w: Dictionary) -> Array:
	for n: String in STORES:
		if not _there(n):
			continue
		for v: String in STORES[n]:
			var d: Dictionary = _script(n).get(v)
			for x in d:
				if _holds(d[x], o) and not w["on"].has("%s.%s %s" % [n, v, x]):
					return [n, v, x]
	return []


static func _holds(v, o: Object) -> bool:
	if v is Object:
		return v == o
	if v is Array:
		for x in v:
			if (x is Object or x is Array or x is Dictionary) and _holds(x, o):
				return true
	elif v is Dictionary:
		for x in v.values():
			if (x is Object or x is Array or x is Dictionary) and _holds(x, o):
				return true
	return false


# A value as plain data: resources go in w["res"] once each and are pointed at by number. {"@no": why} if it can't be kept.
static func _enc(v, w: Dictionary):
	match typeof(v):
		TYPE_OBJECT:
			if v == null:
				return null
			return _enc_res(v, w)
		TYPE_ARRAY:
			var out := []
			for x in v:
				var e = _enc(x, w)
				if e is Dictionary and e.has("@no"):
					return e
				out.append(e)
			return {"@a": out, "t": (v as Array).get_typed_builtin()} if (v as Array).is_typed() else out
		TYPE_DICTIONARY:
			var out := {}
			for x in v:
				if x is Object:
					return {"@no": "keyed by an object"}
				var e = _enc(v[x], w)
				if e is Dictionary and e.has("@no"):
					return e
				out[x] = e
			return {"@d": out}
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return {"@no": "a %s" % type_string(typeof(v))}
	return v


static func _enc_res(o: Object, w: Dictionary):
	var id := o.get_instance_id()
	if w["ids"].has(id):
		return {"@r": w["ids"][id]}
	var e = null
	if o is Material:
		e = _material_name(o)
		if e == null:
			return {"@no": "a material of its own (%s)" % (o.shader.code.md5_text().left(6) if o is ShaderMaterial else o.get_class())}
	elif o.get_script() != null or not o is Resource:
		return {"@no": "a %s" % o.get_class()}
	elif o is ArrayMesh:
		if o.shadow_mesh != null:
			return {"@no": "a shadow mesh"}
		var surfaces := []
		for s: Dictionary in o.get("_surfaces"):
			if int(s.get("vertex_count", 0)) == 0:
				# (Dec 27: the engine makes no surface without corners, so this one was lost. Seen without a window only, when two
				# threads made meshes at once. Kept, the hole would be there at every start till the next update. A mesh with no surface at all is one that was made so.)
				w["lost"] = true
				return {"@no": "a mesh that is lost"}
			var c := s.duplicate()
			var m = c.get("material")
			c.erase("material")
			var me = null
			if m != null:   # (a walk-in's surface is named after its material: "m12")
				var num := str(c.get("name", ""))
				if num.begins_with("m") and num.substr(1).is_valid_int() and _script("hollow_buildings")._mat(int(num.substr(1)), Graphics.quality <= 0) == m:
					me = {"hb": int(num.substr(1))}
				else:
					me = _enc(m, w)
			if me is Dictionary and me.has("@no"):
				return me
			surfaces.append([c, me])
		e = {"mesh": surfaces, "name": o.resource_name, "box": o.custom_aabb}   # (the box: eyes in a bush that its shader moves about, peepers.gd)
		if o.get_blend_shape_count() > 0:   # (a parasol that folds: how far each corner goes is with its surface)
			e["shapes"] = [o.get("_blend_shape_names"), o.blend_shape_mode]
	elif o is MultiMesh:
		var buf: PackedFloat32Array = o.buffer
		if o.instance_count > 0 and buf.is_empty():
			# (Without a window the engine only remembers places set whole: multi_fill.gd. The piece isn't kept at all, or
			# what is noted as "can't be kept" would hold for the game too.)
			w["lost"] = true
			return {"@no": "a MultiMesh whose places are lost"}
		var me = _enc(o.mesh, w)
		if me is Dictionary and me.has("@no"):
			return me
		e = {"multi": [o.transform_format, o.use_colors, o.use_custom_data, o.instance_count, o.visible_instance_count, o.custom_aabb, buf], "of": me}
	elif o is Shape3D or o is PrimitiveMesh:
		var vals := {}
		for p in o.get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and not p["name"] in ["resource_path", "resource_name", "resource_local_to_scene", "resource_scene_unique_id", "script"]:
				var x = _enc(o.get(p["name"]), w)
				if x is Dictionary and x.has("@no"):
					return x
				vals[p["name"]] = x
		e = {"plain": o.get_class(), "vals": vals}
	elif o.get_class() == "ImageTexture":   # (painted as it was built: a ragged edge, a leaf)
		var im: Image = o.get_image()
		if im == null or im.is_empty():
			return {"@no": "an empty ImageTexture"}
		e = {"image": [im.get_width(), im.get_height(), im.has_mipmaps(), im.get_format(), im.get_data()]}
	else:
		return {"@no": "a %s" % o.get_class()}
	if not o is Material and not e.has("plain") and not o.get_meta_list().is_empty():   # (what a script has noted on it; a "plain" one's are among its properties)
		var notes := {}
		for n in o.get_meta_list():
			var x = _enc(o.get_meta(n), w)
			if x is Dictionary and x.has("@no"):
				return x
			notes[n] = x
		e["notes"] = notes
	w["ids"][id] = w["res"].size()
	w["res"].append(e)
	return {"@r": w["ids"][id]}


static func _material_name(o: Material):
	if o.resource_path.begins_with("res://"):
		return {"file": o.resource_path}
	for m: Array in MATERIALS:
		if not _there(m[0]):
			continue   # (nobody has asked it for one)
		var d: Dictionary = _script(m[0]).get(m[1])
		var x = d.find_key(o)
		if x == null:
			continue
		var from: String = m[4] if m.size() > 4 else m[0]
		for args: Array in _args(x, m[3] if m.size() > 3 else "", _script(m[0])):
			if _script(from).callv(m[2], args) == o:
				return {"mat": [from, m[2], args]}
	for n: String in NOTED:
		if _there(n) and (_script(n).get("recipes") as Dictionary).has(o):
			var how: Array = _script(n).get("recipes")[o]
			if _script(n).callv(how[0], how[1]) != o:
				continue
			var args := []
			for x in how[1]:
				var me = {"@m": _material_name(x)} if x is Material else x
				if x is Material and me["@m"] == null:
					return null
				args.append(me)
			return {"noted": [n, how[0], args]}
	if o is ShaderMaterial and o.get_shader_parameter("leaf") != null and o.get_shader_parameter("solid") != null:
		var args := [float(o.get_shader_parameter("leaf")), bool(o.get_shader_parameter("solid"))]
		if _script("classic_props").clump_mat(args[0], args[1]) == o:   # (a leafy mass)
			return {"args": ["classic_props", "clump_mat", args]}
	if o is StandardMaterial3D and o.vertex_color_use_as_albedo:
		var args := [Color.WHITE, float("%.4f" % o.roughness), float("%.4f" % o.metallic)]
		if _script("refined_models")._cache.has("paint_%s_%s_%s" % [args[0].to_html(), args[1], args[2]]) and _script("refined_models")._paint(args[0], args[1], args[2]) == o:
			return {"args": ["refined_models", "_paint", args]}
	for m: Array in ONE_MATERIAL:
		if _there(m[0]) and _script(m[0]).callv(m[1], m.slice(2)) == o:
			return {"one": m}
	return null


# What a material's function may have been given, from its name in the script's dictionary: [what it is given, ...], one after the other.
static func _args(x, how: String, script: GDScript) -> Array:
	if how == "" or how == "list":
		return [[x] if how == "" else x]
	if how == "twice":   # (the number twice, and one more in low detail)
		return [[int(x) / 2, int(x) % 2 == 1]] if x is int else []
	var s := str(x)
	if how.begins_with("with "):   # (only the names that begin so)
		return [[s]] if s.begins_with(how.trim_prefix("with ")) else []
	if how.begins_with("after "):   # (what follows it: a word, or a number)
		var rest := s.trim_prefix(how.trim_prefix("after "))
		return [] if rest == s else [[int(rest) if rest.is_valid_int() else rest]]
	if how.begins_with("in "):   # (only the names in that table of its script's)
		return [[s]] if (script.get_script_constant_map()[how.trim_prefix("in ")] as Dictionary).has(s) else []
	if how == "white":   # ("wood|ffffff": what it is, not tinted)
		var what := s.trim_suffix("|ffffff")
		return [] if what == s else [[int(what) if what.is_valid_int() else what]]
	if how == "look 3":
		return [[s, 3]]
	if how == "lava":
		return [[int(s.trim_prefix("lava_"))]] if s.begins_with("lava_") else []
	if how == "part low":
		if not s.begins_with("part_"):
			return []
		s = s.trim_prefix("part_")
	if s.length() < 3 or s[-2] != "_" or not s[-1].is_valid_int():
		return [[s]] if how == "a look" else []
	if how == "a look":   # ("lh_lens_2": of a look, mostly that one. Never asked for as "lh_lens_2": it is there now and won't be in the next run)
		var first := s[-1].to_int()
		return range(4).map(func(i: int) -> Array: return [s.left(-2), (first + i) % 4])
	return [[s.left(-2)]] if how == "but low" else [[s.left(-2), s.ends_with("1")]]   # ("gold_0": what it is of, and whether low detail)


# The material of that name, or null if this isn't one.
static func _material(e: Dictionary):
	if e.has("file"):
		return load(e["file"])
	if e.has("mat"):
		return _script(e["mat"][0]).callv(e["mat"][1], e["mat"][2])
	if e.has("args"):
		return _script(e["args"][0]).callv(e["args"][1], e["args"][2])
	if e.has("one"):
		return _script(e["one"][0]).callv(e["one"][1], e["one"].slice(2))
	if e.has("noted"):
		return _script(e["noted"][0]).callv(e["noted"][1], (e["noted"][2] as Array).map(func(x): return _material(x["@m"]) if x is Dictionary and x.has("@m") else x))
	return null


# ---------------- reading ----------------

# Gives back the names of what can't be kept of this piece.
static func _read(k: String) -> Dictionary:
	var p := find(k)
	var data = _take(p)
	if data == null:
		if not FileAccess.file_exists(p):
			return {}
		data = _load(p)
		if data == null:
			if p.begins_with(dir):
				DirAccess.remove_absolute(p)   # (damaged: made again)
			return {}
	if PieceCopies.helped:
		misses += 1   # (made by a copy just now: as new to this PC as what is made here, its shaders too. main.gd asks for that)
	else:
		hits += 1
	_took[short(k)] = snappedf(data[3], 0.1)
	var live := []        # the file's resources, as they are in this run
	live.resize((data[1] as Array).size())
	for e: Array in data[0]:
		var d: Dictionary = _script(e[0]).get(e[1])
		var x = e[2]
		if x is Dictionary and x.has("@id"):
			var o = _live(int(x["@id"]), data[1], live)
			if o == null:
				continue
			x = o.get_instance_id() if x["rest"] == null else str(x["front"]) + str(o.get_instance_id()) + str(x["rest"])
		if d.has(x):
			_match(d[x], e[4], live)   # (made or read already: the entries about its meshes are about those)
			continue
		var v = _dec(e[4], data[1], live)
		if v is Dictionary and v.has("@no"):
			continue
		d[x] = v
	return data[2]


static func _load(p: String):
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null or f.get_length() < 32:
		return null
	var size := f.get_64()
	var packed_size := f.get_64()
	if packed_size != f.get_length() - 32 or size <= 0 or size > 1 << 30:
		return null
	var packed := f.get_buffer(packed_size)
	if f.get_buffer(16) != _sum(packed):
		return null
	var data = bytes_to_var(packed.decompress(size, FileAccess.COMPRESSION_ZSTD))
	if not data is Array or data.size() != 4:
		return null
	data.append(size)
	return data


# ---------------- ahead of time (Dec 25) ----------------
# The files the remembered map and its round's props took are noted once they are there (`note`), and the next start reads them on a
# few threads while the game's own loading screen is up: they come out as plain numbers and lists, and only _read makes meshes
# of them, one thread at a time as ever. Nothing hangs on it: a file no thread has got to is read when it is asked for, as
# before, and what nobody asks for (another map, other settings) is dropped.
# (Not the scripts that are read late: a script being read holds the engine's one lock for that, and cottage.gd loads another meanwhile:
# two threads at it could wait for each other for good.)

const NOTE := "ahead.json"
const READERS := 2             # at the most: Godot gives such work about a third of the processors, and others want them too
const HELD_MOST := 96 << 20    # bytes unpacked and waiting for whoever asks: the threads rest meanwhile

static var _used := {}         # the files this run asked for
static var _ahead := {}        # file -> what is in it; null while a thread is still reading it
static var _todo := []         # files no thread has begun with
static var _held := 0
static var _readers := 0       # threads at it
static var _ahead_lock := Mutex.new()   # for all five


static func read_ahead() -> void:
	if not enabled:
		return
	var f := FileAccess.open(dir + NOTE, FileAccess.READ)
	var was = JSON.parse_string(f.get_as_text()) if f != null else null
	if not was is Dictionary or not was.get("files") is Array or str(was.get("version")) != version():
		return
	_ahead_lock.lock()
	_todo = (was["files"] as Array).map(func(n): return str(n) if str(n).begins_with(brought) else dir + str(n).get_file())
	_ahead_lock.unlock()
	_more_readers()


static func _more_readers() -> void:
	_ahead_lock.lock()
	var n := 0
	if not _todo.is_empty() and _held < HELD_MOST >> 1:
		n = clampi((OS.get_processor_count() >> 2) - 1, 0, READERS) - _readers
		_readers += maxi(n, 0)
	_ahead_lock.unlock()
	for i in n:
		BgTasks.add(_reader, "kept pieces")


static func _reader() -> void:
	while true:
		_ahead_lock.lock()
		if BgTasks.stopping or _todo.is_empty() or _held > HELD_MOST:
			_readers -= 1
			_ahead_lock.unlock()
			return
		var p: String = _todo.pop_front()
		_ahead[p] = null
		_ahead_lock.unlock()
		var data = _load(p)
		_ahead_lock.lock()
		if data == null:
			_ahead.erase(p)   # (gone, or damaged: whoever asks for it finds out)
		elif _ahead.has(p):   # (not dropped meanwhile)
			_ahead[p] = data
			_held += int(data[4])
		_ahead_lock.unlock()


# What was in it, or null: it was not read ahead. (Waits for a thread that is at it just now.)
static func _take(p: String):
	for i in 10000:   # (2 s at the most: then it is read here)
		_ahead_lock.lock()
		_used[p] = true
		var got = _ahead.get(p)
		var begun := _ahead.has(p)
		if got != null:
			_ahead.erase(p)
			_held -= int(got[4])
		elif not begun:
			_todo.erase(p)
		_ahead_lock.unlock()
		if got != null or not begun:
			if got != null:
				_more_readers()
			return got
		OS.delay_usec(200)
	return null


# Nobody will ask for the rest.
static func drop() -> void:
	_ahead_lock.lock()
	_todo.clear()
	_ahead.clear()
	_held = 0
	_ahead_lock.unlock()


# The remembered map and its round's props are there: what they took is noted for the next start.
static func note() -> void:
	drop()
	if not enabled or not DirAccess.dir_exists_absolute(dir):
		return
	_ahead_lock.lock()
	var files := _used.keys()
	_ahead_lock.unlock()
	files = files.filter(func(p): return FileAccess.file_exists(p)).map(func(p): return str(p) if str(p).begins_with(brought) else str(p).get_file())
	var text := JSON.stringify({"version": version(), "files": files, "build": PieceCopies.build(), "map": PieceCopies.map, "took": _took})
	if not FileAccess.file_exists(dir + NOTE) or FileAccess.get_file_as_string(dir + NOTE) != text:
		var f := FileAccess.open(dir + NOTE, FileAccess.WRITE)
		if f != null:
			f.store_string(text)


# What the pieces of the last noted map took to make, whichever build made them (piece_copies.gd: the dearest first).
static func took_before() -> Dictionary:
	var was = JSON.parse_string(FileAccess.get_file_as_string(dir + NOTE)) if FileAccess.file_exists(dir + NOTE) else null
	return was["took"] if was is Dictionary and was.get("took") is Dictionary else {}


static func _match(v, e, live: Array) -> void:
	if e is Dictionary:
		if e.has("@r"):
			if v is Object:
				live[int(e["@r"])] = v
		elif e.has("@d") and v is Dictionary:
			for x in e["@d"]:
				if v.has(x):
					_match(v[x], e["@d"][x], live)
		elif e.has("@a") and v is Array:
			_match(v, e["@a"], live)
	elif e is Array and v is Array and e.size() == v.size():
		for i in e.size():
			_match(v[i], e[i], live)


static func _dec(e, res: Array, live: Array):
	if e is Array:
		var out := []
		for x in e:
			var v = _dec(x, res, live)
			if v is Dictionary and v.has("@no"):
				return v
			out.append(v)
		return out
	if e is Dictionary:
		if e.has("@r"):
			var o = _live(int(e["@r"]), res, live)
			return o if o != null else {"@no": true}
		if e.has("@d"):
			var out := {}
			for x in e["@d"]:
				var v = _dec(e["@d"][x], res, live)
				if v is Dictionary and v.has("@no"):
					return v
				out[x] = v
			return out
		if e.has("@a"):
			var v = _dec(e["@a"], res, live)
			return Array(v, e["t"], &"", null) if v is Array else v
	return e


static func _live(i: int, res: Array, live: Array):
	if live[i] != null:
		return live[i]
	var e: Dictionary = res[i]
	var o = _material(e)
	if e.has("mesh"):
		var surfaces := []
		for s: Array in e["mesh"]:
			var c: Dictionary = s[0]
			if s[1] != null:
				c["material"] = _script("hollow_buildings")._mat(int(s[1]["hb"]), Graphics.quality <= 0) if s[1].has("hb") else _dec(s[1], res, live)
				if not c["material"] is Material:
					return null
			surfaces.append(c)
		o = ArrayMesh.new()
		if e.has("shapes"):   # (before the surfaces: they are read by how many there are)
			o.set("_blend_shape_names", e["shapes"][0])
			o.blend_shape_mode = e["shapes"][1]
		o.set("_surfaces", surfaces)
		o.resource_name = e["name"]
		o.custom_aabb = e["box"]
	elif e.has("multi"):
		var mesh = _dec(e["of"], res, live) if e["of"] != null else null
		if mesh is Dictionary:
			return null
		var m: Array = e["multi"]
		o = MultiMesh.new()
		o.transform_format = m[0]
		o.use_colors = m[1]
		o.use_custom_data = m[2]
		o.mesh = mesh
		o.instance_count = m[3]
		o.visible_instance_count = m[4]
		o.custom_aabb = m[5]
		if m[3] > 0:
			o.buffer = m[6]
	elif e.has("image"):
		var im: Array = e["image"]
		o = ImageTexture.create_from_image(Image.create_from_data(im[0], im[1], im[2], im[3], im[4]))
	elif e.has("plain"):
		o = ClassDB.instantiate(e["plain"])
		for n in e["vals"]:
			var v = _dec(e["vals"][n], res, live)
			if v is Dictionary and v.has("@no"):
				return null
			o.set(n, v)
	for n in e.get("notes", {}):
		var v = _dec(e["notes"][n], res, live)
		if v is Dictionary and v.has("@no"):
			return null
		o.set_meta(n, v)
	live[i] = o
	return o
