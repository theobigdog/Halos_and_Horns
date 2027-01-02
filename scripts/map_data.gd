# Maps are plain data: a list of pieces (what, where, how big, which way, what
# colour) and nothing else. No code, so a map someone sends you can't do anything
# but be a map. Everything read from a file goes through clean() first: unknown
# piece types are dropped, numbers are clamped, and the whole thing is size-capped.
#
# Format (JSON):
# {
#   "format": 1, "name": "...", "author": "...",
#   "size": 28,             # half the width of the play area (walls go around it)
#   "outline": [0.9, ...],  # only on a map that isn't square: how far out its wall stands all round (map_edge.gd)
#   "ceiling": 24,          # how high anyone can fly
#   "ground_color": "#598c4c", "wall_color": "#807a85",
#   "random_props": 45,     # props scattered at random each round, on top of placed ones
#   "pieces": [ {"type": "block", "pos": [x, y, z], "size": [x, y, z], "rot": [x, y, z] (degrees), "color": "#rrggbb"}, ... ]
#   (each piece may also have an "id", used when building together online)
# }
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
static var GroundBlock: GDScript:
	get:
		if GroundBlock == null:
			GroundBlock = load("res://scripts/ground_block.gd")
		return GroundBlock
static var Terrain: GDScript:
	get:
		if Terrain == null:
			Terrain = load("res://scripts/terrain.gd")
		return Terrain
static var HollowBuildings: GDScript:
	get:
		if HollowBuildings == null:
			HollowBuildings = load("res://scripts/hollow_buildings.gd")
		return HollowBuildings
const Models = preload("res://scripts/models.gd")
const MapEdge = preload("res://scripts/map_edge.gd")
const SafeFile = preload("res://scripts/safe_file.gd")
const WaterSheet = preload("res://scripts/water_sheet.gd")
const MapDeal = preload("res://scripts/map_deal.gd")

const FORMAT := 1
# The maps that come with the game. The Playground stays FIRST: the game starts on it and falls back to it (main.gd), so
# it has to be small. Saving one of these from Creative makes your own copy (is_saveable). tests/test_builtin_maps.gd
const BUILT_IN := ["res://maps/playground.json", "res://maps/lava_swamp.json", "res://maps/ash_island.json", "res://maps/snowed_in.json", "res://maps/last_call.json",
		"res://maps/restless_acre.json", "res://maps/undercroft.json",
		"res://maps/cloud_nine.json", "res://maps/last_resort.json", "res://maps/day_care.json", "res://maps/everything_must_go.json",
		"res://maps/well_done.json", "res://maps/do_not_touch.json", "res://maps/no_refunds.json", "res://maps/take_a_number.json", "res://maps/halo_works.json", "res://maps/choir_practice.json", "res://maps/lost_and_found.json",
		"res://maps/battleground_polished.json", "res://maps/stairway_under_repair.json"]
# What they are called, as their files say (tests/test_builtin_maps.gd compares). Every start asks (report.gd) and so does the list of maps: 0.07 s to read it out of the files.
const NAMES := {"res://maps/playground.json": "Playground", "res://maps/lava_swamp.json": "Lava Swamp", "res://maps/ash_island.json": "Ash Island", "res://maps/snowed_in.json": "Snowed In",
		"res://maps/last_call.json": "Last Call", "res://maps/restless_acre.json": "Restless Acre", "res://maps/undercroft.json": "The Undercroft", "res://maps/cloud_nine.json": "Cloud Nine",
		"res://maps/last_resort.json": "The Last Resort", "res://maps/day_care.json": "Cherub Day Care", "res://maps/everything_must_go.json": "Everything Must Go",
		"res://maps/well_done.json": "Well Done", "res://maps/do_not_touch.json": "Do Not Touch", "res://maps/no_refunds.json": "No Refunds", "res://maps/take_a_number.json": "Take a Number",
		"res://maps/halo_works.json": "Halo Works", "res://maps/choir_practice.json": "Choir Practice", "res://maps/lost_and_found.json": "Lost & Found",
		"res://maps/battleground_polished.json": "Battleground", "res://maps/stairway_under_repair.json": "Stairway Under Repair"}
# (automated runs are headless and keep their maps apart from the player's own: the tests save, autosave and
# delete maps here)
static var USER_DIR := "user://maps_headless" if DisplayServer.get_name() == "headless" else "user://maps"
const MAX_BYTES := 2 * 1024 * 1024
const MAX_PIECES := 5000
const MAX_COORD := 500.0
# Ted, Dec 22: "I don't want any playable zone of a map to have a gigantic footprint, period". Past this half-width
# (100 m across) Creative says so; it never stops you. A first guess: Battleground is 64 m across.
const BIG_HALF := 50.0
# (Sara, Nov 28: "on structures, allow extend to go further in the x and z directions". They were 100 in a row and
# 400 in a floor: with tiles scaled down to half a metre, a 10 m square was as far as a floor would pull.)
const MAX_REPEAT := 200
const MAX_GRID := 1600           # copies in one floor, at most

# Piece types and what each one needs.
#   block / cylinder: solid shapes (size, rot, color)
#   prop: a real, possessable prop placed by hand ("prop": type, rot; "deal": group, "stray": m, for one that swaps places with
#         the others of its group each round: map_deal.gd)
#   model: a solid structure from the model catalog ("model": id, rot, "size": scale on each axis, 1 = normal,
#          "repeat": how many copies end to end, for walls and fences dragged longer)
#   building: "kind", "look", "size" (scalable kinds); a straight lava moat also takes "repeat" (sections end to end)
#          (a resort pool: "no_bars": true, "no_sign": true, without them)
#   bouncy_super: a bouncy pad that throws you much higher
#   ice: a slippery sheet ("size": x and z; anyone running on it can slip and fall; "oval": true rounds it)
#   light: a lamp (color, "range" in metres, "energy" brightness; "spot": true + "angle" for a spotlight)
#   (map settings also include "time": "day", "dusk" or "night", "weather" (WEATHERS) and "cycle":
#   minutes for a day/night cycle, 0 = off)
#   bouncy / bouncy_once, shrine, angel_spawn, demon_spawn: special pieces (pos, rot)
#   effect: fireflies, sparkles, fireworks... looks only ("kind", "scale", "amount", "color", "color2", "color3": map_fx.gd)
#   sidewalk: a raised concrete slab ("size"); window: a picture for a window ("size" x/y, "look" 0..4)
static var MapFx: GDScript:
	get:
		if MapFx == null:
			MapFx = load("res://scripts/map_fx.gd")
		return MapFx
static var LightDim: GDScript:   # (a lamp's Brightness: Dec 21)
	get:
		if LightDim == null:
			LightDim = load("res://scripts/light_dim.gd")
		return LightDim
const TYPES := ["block", "cylinder", "prop", "model", "light", "ice", "sidewalk", "window", "ground", "building", "bouncy", "bouncy_once", "bouncy_super", "shrine", "angel_spawn", "demon_spawn", "portal", "effect", "water"]
const SHAPED := ["block", "cylinder"]


static func load_file(path: String) -> Dictionary:
	return from_text(read_text(path))


# A map file as text, "" if there's none to read (the file only, so a background task may do it: main._map_work).
static func read_text(path: String) -> String:
	if path == "":
		return ""
	var b := PackedByteArray()
	var f := FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	if f != null and f.get_length() <= MAX_BYTES:
		b = f.get_buffer(f.get_length())
	if is_saveable(path) and not whole(b):
		var kept := _kept_copy(path)   # (a save cut short by a crash or a power cut)
		if kept != "":
			return kept
	return b.get_string_from_utf8()


# Is this all of a map file? (Ours end on a bracket at the start of a line, which nothing before the end does; anything
# else, a file somebody wrote by hand say, is read to find out.)
static func whole(b: PackedByteArray) -> bool:
	if b.is_empty() or b.size() > MAX_BYTES or b.has(0):   # (zeros: a power cut)
		return false
	var end := b.slice(-4).get_string_from_utf8().replace("\r", "").strip_edges(false, true)
	return end.ends_with("\n}") or JSON.parse_string(b.get_string_from_utf8()) is Dictionary


static func _kept_copy(path: String) -> String:
	if is_shared(path):
		return FileAccess.get_file_as_string(_spare(path)) if FileAccess.file_exists(path) and FileAccess.file_exists(_spare(path)) \
				and whole(FileAccess.get_file_as_bytes(_spare(path))) else ""
	return SafeFile.read(path, whole).get_string_from_utf8()


# Where a map waits on this PC while it is written into the shared folder.
static func _spare(path: String) -> String:
	return "%s_saving/%s.json" % [USER_DIR, path.md5_text()]


# (One that was checked before comes off the disk as it came out then: Dec 30. The checking itself is 0.05 s, but to ask what a hot tub's
# lights may be, or how many looks a sign has, it reads up to 70 building scripts, which were 3 to 4 s of every start.)
static func from_text(text: String) -> Dictionary:
	if text == "" or text.length() > MAX_BYTES:
		return {}
	var MapCache: GDScript = load("res://scripts/map_cache.gd")
	var kept: Dictionary = MapCache.checked(text)
	if not kept.is_empty():
		return kept
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var m := clean(parsed)
	MapCache.keep_checked(text, m)
	return m


static func to_text(map: Dictionary) -> String:
	return JSON.stringify(clean(map), " ")


# What's in a map file now, as a short fingerprint of its bytes ("" = no such file). "Did someone else save this
# since I opened it?" is asked of this, not of the file's time: a synced folder (Google Drive on G:) may change
# a file's time by itself as it syncs, which made "saved as a copy" fire on nobody's save (Ted, Dec 4).
static func disk_sig(path: String) -> String:
	return FileAccess.get_md5(path) if path != "" and FileAccess.file_exists(path) else ""


# "Ted, Fri 8:42 pm" for the last save stamped in a map (Creative stamps who and when as it saves), or "".
static func saved_note(m: Dictionary) -> String:
	var who := str(m.get("saved_by", ""))
	var at := int(m.get("saved_at", 0))
	if at <= 0:
		return ""
	return ("%s, %s" % [who, when_text(at)]) if who != "" else when_text(at)


static func when_text(unix: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	var h := int(d["hour"])
	var days := ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
	return "%s %d:%02d %s" % [days[int(d["weekday"]) % 7], (h + 11) % 12 + 1, int(d["minute"]), "am" if h < 12 else "pm"]


# False if it isn't all there afterwards (a full disk, a folder that went away), or couldn't be opened again (too_much).
# safe_file.gd: a save cut short never costs the map as it was.
static func save_file(map: Dictionary, path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var data := to_text(map).to_utf8_buffer()
	if data.size() > MAX_BYTES or map.get("pieces", []).size() > MAX_PIECES:
		return false
	if is_shared(path):
		return SafeFile.write_in_place(path, data, whole, _spare(path))
	return SafeFile.write(path, data, whole)


# Why save_file won't take this map at all, in words ("": it will): read_text and clean would refuse it, or cut it short.
static func too_much(map: Dictionary) -> String:
	if map.get("pieces", []).size() > MAX_PIECES:
		return "a map can have %d pieces" % MAX_PIECES
	if to_text(map).to_utf8_buffer().size() > MAX_BYTES:
		return "a map file can be %d MB, and painted ground takes the most room" % (MAX_BYTES / 1048576)
	return ""


# A shared maps folder (Ted, Nov 25): any folder on this PC, e.g. one OneDrive / Dropbox / Google Drive
# keeps in sync between friends' computers. Its maps show up next to your own, and Creative can save there.
# "" = none. (Settings & controls; main.gd keeps it in the settings file.)
static var shared_dir := ""


static func has_shared() -> bool:
	return shared_dir != "" and DirAccess.dir_exists_absolute(shared_dir)


# Is this a map file we may save over (our own folder or the shared one), not a built-in one?
static func is_saveable(path: String) -> bool:
	return path.begins_with(USER_DIR) or is_shared(path)


static func is_shared(path: String) -> bool:
	return shared_dir != "" and path != "" and path.begins_with(shared_dir)


# The name of the map in a file, "" if there is none. The file is read again only when its time or its size is another
# (not a file of the last seconds: its time wouldn't tell two saves in one second apart).
static var _names := {}    # path -> [its time, its size, the name]


static func _name_in(path: String) -> String:
	if NAMES.has(path):
		return NAMES[path]
	var at := FileAccess.get_modified_time(path)
	var size := FileAccess.get_size(path)
	var was: Array = _names.get(path, [])
	if not was.is_empty() and was[0] == at and was[1] == size:
		return was[2]
	# (only its name, Dec 25: the list read and checked every piece of every map, half a second and more of each start)
	var text := read_text(path)
	var raw = JSON.parse_string(text) if text != "" and text.length() <= MAX_BYTES else null
	var called := _text(raw.get("name"), "Untitled map", 40) if raw is Dictionary else ""   # (as clean gives it)
	if called != "" and absf(Time.get_unix_time_from_system() - at) > 3.0:
		_names[path] = [at, size, called]
	return called


# Every map we can play: built-in ones first, then the player's own, then the shared folder's.
static func list_maps() -> Array:
	var out := []
	for p in BUILT_IN:
		var called := _name_in(p)
		if called != "":
			out.append({"path": p, "name": called, "built_in": true})
	DirAccess.make_dir_recursive_absolute(USER_DIR)
	var d := DirAccess.open(USER_DIR)
	if d:
		var files := Array(d.get_files())
		for fname in files.duplicate():   # (a save stopped at its very last step: safe_file.gd)
			var its: String = fname.trim_suffix(".new")
			if fname.ends_with(".json.new") and not its in files:
				SafeFile.finish(USER_DIR + "/" + its, whole)
				files.append(its)
		files.sort()
		for fname in files:
			if fname.ends_with(".json"):
				var called := _name_in(USER_DIR + "/" + fname)
				if called != "":
					out.append({"path": USER_DIR + "/" + fname, "name": called, "built_in": false, "shared": false})
	if has_shared():
		var sd := DirAccess.open(shared_dir)
		if sd:
			var sfiles := Array(sd.get_files())
			sfiles.sort()
			for fname in sfiles:
				if fname.ends_with(".json"):
					var called := _name_in(shared_dir.path_join(fname))
					if called != "":
						out.append({"path": shared_dir.path_join(fname), "name": called, "built_in": false, "shared": true,
								"open_by": lock_holder(shared_dir.path_join(fname))})
	# (two files holding a map of the same name: say which file each is, so they can be told apart)
	var seen := {}
	for e in out:
		seen[e["name"]] = int(seen.get(e["name"], 0)) + 1
	for e in out:
		if seen[e["name"]] > 1 and not e["built_in"]:
			e["name"] = "%s  [%s]" % [e["name"], str(e["path"]).get_file().get_basename()]
	return out


# ---- One builder at a time (Ted, Nov 29: "It would be much better if the map was 'locked' in use by the other
# player who was there first, whether solo or Build together... show the username of whoever is currently
# accessing the map, so you know who to ask to join.") ----
# Whoever has a shared-folder map open in Creative (alone, or hosting Build together) keeps a little file next
# to it, "<map>.json.lock": who, which running game, and when it was last renewed. The folder sync carries it to
# everyone else, whose game then refuses to open that map and says who has it. It is renewed every LOCK_BEAT
# seconds and counts for LOCK_FRESH seconds, so a game that crashed lets go by itself. (The sync takes a few
# seconds: two people opening the same map in the same breath can still both get in, and then the older
# "saved as a copy" rule is what keeps either from wiping the other's work.) Maps in your own folder are on
# your PC only and need none of this.
const LOCK_BEAT := 45.0
const LOCK_FRESH := 240.0
static var _lock_id := ""


static func lock_id() -> String:
	if _lock_id == "":
		_lock_id = "%d-%d-%d" % [OS.get_process_id(), int(Time.get_unix_time_from_system()), Time.get_ticks_usec() % 1000000]
	return _lock_id


# This PC, without saying which (a short hash), so a lock can tell its own PC's copies of the game apart.
static func pc_tag() -> String:
	return ("halos-and-horns:pc:" + OS.get_unique_id()).sha256_text().substr(0, 16)


static func _read_lock(path: String) -> Dictionary:
	var lp := path + ".lock"
	if not is_shared(path) or not FileAccess.file_exists(lp):
		return {}
	var f := FileAccess.open(lp, FileAccess.READ)
	if f == null or f.get_length() > 2000:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


# Who else has this map open right now ("" = nobody: free, ours, or a lock nobody has renewed).
static func lock_holder(path: String) -> String:
	var d := _read_lock(path)
	if d.is_empty() or str(d.get("id", "")) == lock_id() or d.get("free", false):
		return ""
	if absf(Time.get_unix_time_from_system() - float(d.get("time", 0.0))) > LOCK_FRESH:
		return ""
	# Another copy of the game on THIS PC (one left running hidden after its window closed kept the lock fresh,
	# Dec 5): a newer copy takes over, and one that has ended counts for nothing.
	if str(d.get("pc", "")) == pc_tag():
		var ids := str(d.get("id", "")).split("-")
		if ids.size() < 2 or not OS.is_process_running(int(ids[0])) or int(ids[1]) <= int(lock_id().split("-")[1]):
			return ""
	var who := _text(d.get("who", ""), "", 16)
	return who if who != "" else "Someone"


# Take (or renew) the lock. False if someone else holds it.
static func take_lock(path: String, who: String) -> bool:
	if not is_shared(path):
		return true
	if lock_holder(path) != "":
		return false
	var f := FileAccess.open(path + ".lock", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"who": who.substr(0, 16), "id": lock_id(), "pc": pc_tag(), "time": int(Time.get_unix_time_from_system())}))
	return true


# Letting go after saving leaves a handover note in the lock file instead of deleting it (Ted, Dec 4: taking turns
# on a shared map, they "weren't seeing each others' changes"): who let go, when, and the fingerprint of the map
# file as they left it. The folder may bring the note before the map itself; `not_here_yet` reads it on the next
# person's PC. Nothing saved (only looked, or saved elsewhere as a copy): no note, what's there is what was there.
static func release_lock(path: String, saved := false) -> void:
	if path == "" or str(_read_lock(path).get("id", "")) != lock_id():
		return
	if not saved:
		DirAccess.remove_absolute(path + ".lock")
		return
	var d := _read_lock(path)
	var f := FileAccess.open(path + ".lock", FileAccess.WRITE)
	if f == null:
		DirAccess.remove_absolute(path + ".lock")
		return
	f.store_string(JSON.stringify({"who": str(d.get("who", "")).substr(0, 16), "id": lock_id(), "free": true,
			"time": int(Time.get_unix_time_from_system()), "file": disk_sig(path)}))


# Someone let go of this map after saving a version that hasn't reached this PC yet (the note came through the
# folder, the map file hasn't): "Ted, Fri 8:42 pm", or "" when what's here is what they left (or there's no note,
# or it's our own, or it's more than a day old: the folder must have settled by then).
static func not_here_yet(path: String) -> String:
	var d := _read_lock(path)
	if d.is_empty() or not d.get("free", false) or str(d.get("id", "")) == lock_id():
		return ""
	var t := int(d.get("time", 0))
	if absf(Time.get_unix_time_from_system() - t) > 86400.0:
		return ""
	var want := str(d.get("file", ""))
	if want == "" or want == disk_sig(path):
		return ""
	var who := _text(d.get("who", ""), "", 16)
	return ("%s, %s" % [who, when_text(t)]) if who != "" else when_text(t)


static func user_path_for(map_name: String, shared := false) -> String:
	var safe := ""
	for ch in map_name.to_lower():
		safe += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	safe = safe.strip_edges().substr(0, 40)
	var dir := shared_dir if shared and has_shared() else USER_DIR
	return dir.path_join("%s.json" % (safe if safe.replace("_", "") != "" else "map"))


static func empty_map(map_name := "New map") -> Dictionary:
	return clean({"name": map_name, "size": 28, "random_props": 0, "pieces": [
		{"type": "angel_spawn", "pos": [0, 0.1, -20]},
		{"type": "demon_spawn", "pos": [0, 0.1, 0]},
	]})


# ---------------- checking ----------------

# A lamp's Brightness (light_dim.gd; Dec 21): 0 off .. STEPS twice as bright, whole steps; as made is left out.
static func _keep_bright(p: Dictionary, c: Dictionary) -> void:
	var s := int(_num(p.get("bright"), 0.0, LightDim.STEPS, LightDim.USUAL))
	if s != LightDim.USUAL and LightDim.takes(c):
		c["bright"] = s


static func _num(v, lo: float, hi: float, default: float) -> float:
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		return default
	var f := float(v)
	if is_nan(f) or is_inf(f):
		return default
	return clampf(f, lo, hi)


static func _vec(v, lo: float, hi: float, default: Vector3) -> Vector3:
	if typeof(v) != TYPE_ARRAY or v.size() != 3:
		return default
	return Vector3(_num(v[0], lo, hi, default.x), _num(v[1], lo, hi, default.y), _num(v[2], lo, hi, default.z))


static func _color(v, default: String) -> String:
	if typeof(v) == TYPE_STRING and Color.html_is_valid(v):
		return "#" + Color.html(v).to_html(false)
	return default


static func _text(v, default: String, max_len: int) -> String:
	if typeof(v) != TYPE_STRING:
		return default
	var out := ""
	for ch in v.substr(0, max_len):
		if ch.unicode_at(0) >= 32:
			out += ch
	out = out.strip_edges()
	return out if out != "" else default


static func clean(raw: Dictionary) -> Dictionary:
	var m := {
		"format": FORMAT,
		"name": _text(raw.get("name"), "Untitled map", 40),
		"author": _text(raw.get("author"), "", 40),
		"saved_by": _text(raw.get("saved_by"), "", 16),
		"saved_at": int(_num(raw.get("saved_at"), 0, 4.0e9, 0)),
		"size": _num(raw.get("size"), 10.0, 200.0, 28.0),
		"ceiling": _num(raw.get("ceiling"), 6.0, 120.0, 24.0),
		"ground_color": _color(raw.get("ground_color"), "#598c4c"),
		"wall_color": _color(raw.get("wall_color"), "#807a85"),
		"random_props": int(_num(raw.get("random_props"), 0, 300, 0)),
		"time": raw.get("time") if raw.get("time") in TIMES else "day",
		"weather": raw.get("weather") if raw.get("weather") in WEATHERS else "sunny_cloudy",
		"backdrop": raw.get("backdrop") if raw.get("backdrop") in BACKDROPS else "none",   # scenery past the walls
		"cycle": int(raw.get("cycle", 0)) if typeof(raw.get("cycle")) in [TYPE_INT, TYPE_FLOAT] and int(raw.get("cycle")) in CYCLES else 0,
		"pieces": [],
	}
	# where the play area ends, if it isn't the whole square (map_edge.gd: Ted, Dec 22). A square map has no such key:
	# its file, and its fingerprint, are what they were.
	var outline := MapEdge.clean_outline(raw.get("outline"))
	if not outline.is_empty():
		m["outline"] = outline
	if typeof(raw.get("snowed")) == TYPE_BOOL and raw["snowed"] and m["weather"] == "snow":
		m["snowed"] = true   # its snow has already settled (Dec 23: snowed_look.gd); left out = it builds up over 3 minutes
	if load("res://scripts/map_moods.gd").has(raw.get("mood")):
		m["mood"] = raw["mood"]   # a light of its own (Dec 23: map_moods.gd); left out = what its time and weather have on every map
	if typeof(raw.get("sky")) == TYPE_STRING and raw["sky"] in SKIES:
		m["sky"] = raw["sky"]   # a day sky of its own (Dec 23: bright_days.gd); left out = the usual lavender
	# hills under the map (terrain.gd: Ted, Dec 2). {} = flat
	m["terrain"] = {}
	var ter = raw.get("terrain")
	if Terrain.valid(ter):
		var t := {"biome": ter["biome"], "seed": int(_num(ter.get("seed"), 0.0, 999999.0, 1.0)), "step": float(ter["step"]), "n": int(ter["n"]), "h": ter["h"]}
		if typeof(ter.get("water")) in [TYPE_INT, TYPE_FLOAT]:
			t["water"] = clampf(float(ter["water"]), -5.0, 5.0)
		if ter.get("shaped") == true:
			t["shaped"] = true   # (shaped by hand: a size change stretches it instead of making new hills)
		m["terrain"] = t
	var pieces = raw.get("pieces", [])
	if typeof(pieces) != TYPE_ARRAY:
		pieces = []
	var shrines := 0
	var effects := 0
	var clouds := 0
	var wets := 0
	for p in pieces.slice(0, MAX_PIECES):
		if typeof(p) != TYPE_DICTIONARY or not p.get("type") in TYPES:
			continue
		var t: String = p["type"]
		if t == "prop" and typeof(p.get("prop")) == TYPE_STRING and p["prop"] in HollowBuildings.PLANTS:
			p = p.duplicate()   # (a plant that was a prop: scenery now, Ted, Dec 2)
			p["type"] = "building"
			p["kind"] = p["prop"]
			if typeof(p.get("scale")) in [TYPE_FLOAT, TYPE_INT] and not p.has("size"):
				p["size"] = [float(p["scale"]), float(p["scale"]), float(p["scale"])]
			t = "building"
		if t == "prop" and typeof(p.get("prop")) == TYPE_STRING and (p["prop"] in PropLib.SMALL or p["prop"] in PropLib.HEAPED):   # (too small to be a disguise: scenery, Dec 20; or in a drift of snow, Dec 26)
			p = p.duplicate()
			var pk: String = p["prop"]
			var k := float(p["scale"]) if typeof(p.get("scale")) in [TYPE_FLOAT, TYPE_INT] else 1.0
			if "/" in pk:
				if pk.begins_with("dungeon/candle_thin") and typeof(p.get("state")) in [TYPE_INT, TYPE_FLOAT] and int(p["state"]) > 0:
					pk = "dungeon/candle_thin_lit"   # (it was placed burning)
				k *= PropLib.grown(pk)
				p["type"] = "model"
				p["model"] = pk
			else:
				p["type"] = "building"   # (small_things.gd: built at its grown size)
				p["kind"] = pk
			if not is_equal_approx(k, 1.0) and not p.has("size"):
				p["size"] = [k, k, k]
			p.erase("scale")
			t = p["type"]
		if t == "prop" and typeof(p.get("prop")) == TYPE_STRING and not PropLib.TYPES.has(p["prop"]) and Models.has(p["prop"]):
			p = p.duplicate()   # (a prop that became a structure, like the fire hydrant and dumpster: Nov 25)
			p["type"] = "model"
			p["model"] = p["prop"]
			if typeof(p.get("scale")) in [TYPE_FLOAT, TYPE_INT] and not p.has("size"):
				p["size"] = [float(p["scale"]), float(p["scale"]), float(p["scale"])]   # (a prop's even scale)
			t = "model"
		var c := {"type": t, "pos": _arr(_vec(p.get("pos"), -MAX_COORD, MAX_COORD, Vector3.ZERO))}
		var pid := _id(p.get("id"))
		if pid != "":
			c["id"] = pid
		var grp = p.get("group")
		if typeof(grp) == TYPE_STRING and grp.length() > 0 and grp.length() <= 24 and grp.is_valid_identifier():
			c["group"] = grp   # pieces grouped together in Creative (selected and changed as one)
		if typeof(p.get("power")) in [TYPE_INT, TYPE_FLOAT] and int(p["power"]) >= 1 and int(p["power"]) <= 9999:
			c["power"] = int(p["power"])   # its powerables link (Ted, Dec 10: power_links.gd; Creative's Ctrl + L)
			if typeof(p.get("power_start")) == TYPE_STRING and p["power_start"] in ["on", "off"]:
				c["power_start"] = p["power_start"]   # ...and how it starts each round (left out: as it comes; Dec 24, power_links.gd START)
		if typeof(p.get("locked")) == TYPE_BOOL and p["locked"]:
			c["locked"] = true   # Creative won't move, turn, resize or delete it until unticked (Sara, Dec 13)
		var rot := _vec(p.get("rot"), -360.0, 360.0, Vector3.ZERO)
		if rot != Vector3.ZERO:
			c["rot"] = _arr(rot)
		if t in SHAPED:
			c["size"] = _arr(_vec(p.get("size"), 0.05, 400.0, Vector3.ONE))
			c["color"] = _color(p.get("color"), "#a09080")
		elif t == "ground":   # (Sara, Nov 25: grass, dirt, gravel, landscaping blocks)
			c["look"] = int(_num(p.get("look"), 0.0, float(GroundBlock.KINDS.size() - 1), 0.0))
			if GroundBlock.is_cloud(c):   # (walk-through clouds are dear to draw: so many a map, Dec 21)
				clouds += 1
				if clouds > GroundBlock.CloudBank.MAX_PER_MAP:
					continue
			c["size"] = _arr(GroundBlock.fit(GroundBlock.kind_of(c), _vec(p.get("size"), 0.1, 200.0, Vector3(4, 0.3, 4))))
			if typeof(p.get("color")) == TYPE_STRING:
				c["color"] = _color(p.get("color"), "#ffffff")   # a tint (Ted's wife, Nov 27)
			# its Appearance (Sara, Dec 7): weathered (0, left out), clean, mossy, charred... as a structure's look;
			# paving, slabs and tarmac only (GroundBlock.WEARS)
			var wear := int(_num(p.get("wear"), 0.0, float(LOOKS - 1), 0.0))
			if wear > 0 and GroundBlock.takes_wear(GroundBlock.KINDS.keys()[c["look"]]):
				c["wear"] = wear
			if typeof(p.get("rough")) == TYPE_BOOL and p["rough"] and GroundBlock.takes_rough(GroundBlock.kind_of(c)):
				c["rough"] = true   # a border row gone to seed (Ted, Dec 21)
			var stones: int = GroundBlock.styles(GroundBlock.kind_of(c)).size()
			if stones > 0 and int(_num(p.get("style"), 0.0, stones - 1.0, 0.0)) > 0:
				c["style"] = int(_num(p.get("style"), 0.0, stones - 1.0, 0.0))   # a tile floor's stone (Dec 21)
			if GroundBlock.kind_of(c) in GroundBlock.GRASSES and typeof(p.get("grow")) in [TYPE_INT, TYPE_FLOAT]:
				# the grass slider, moss (0) to a wildflower meadow (Dec 21, grass_growth.gd). An older messy or meadow piece
				# keeps its kind until it has one; from then on it is plain grass, and the lawn's own place is no key at all
				var grow := int(_num(p.get("grow"), 0.0, float(GroundBlock.GrassGrowth.KEMPT), float(GroundBlock.GrassGrowth.LAWN)))
				c["look"] = GroundBlock.KINDS.keys().find("grass")
				if grow != GroundBlock.GrassGrowth.LAWN:
					c["grow"] = grow
			# a shape cut into squares, and a ragged edge (Ted, Dec 2: see ground_block.gd's shaped blocks)
			var edge := _num(p.get("edge"), 0.0, 3.0, 0.0)
			if edge > 0.0:
				c["edge"] = snappedf(edge, 0.05)
			var smooth := _num(p.get("smooth"), 0.0, GroundBlock.MAX_SMOOTH, 0.0)
			if smooth > 0.0:
				c["smooth"] = snappedf(smooth, 0.05)
			var straight := int(_num(p.get("straight"), 0.0, 15.0, 0.0))   # sides that don't blend (bits N E S W: Ted, Dec 13)
			if straight > 0:
				c["straight"] = straight
			if typeof(p.get("blend")) == TYPE_BOOL and not p["blend"]:
				c["blend"] = false   # keeps its own line all round, whatever its shape (ground_mix.gd; Dec 24)
			GroundBlock.Outline.clean(p, c)   # ("round" corners, a "crop" off its sides: Dec 22, ground_outline.gd)
			if GroundBlock.takes_bend(GroundBlock.kind_of(c)):   # (a run that curves, or is cut to meet another: Ted, Dec 21, run_bend.gd)
				var ends: Array = p["cut"] if typeof(p.get("cut")) == TYPE_ARRAY and p["cut"].size() == 2 else [0.0, 0.0]
				var most: float = GroundBlock.RunBend.MOST_CUT
				var fits: Array = GroundBlock.RunBend.fit(c["size"][0], c["size"][2], _num(p.get("bend"), -360.0, 360.0, 0.0),
						_num(ends[0], -most, most, 0.0), _num(ends[1], -most, most, 0.0))
				if absf(fits[0]) >= 0.01:
					c["bend"] = snappedf(fits[0], 0.01)
				if absf(fits[1]) >= 0.01 or absf(fits[2]) >= 0.01:
					c["cut"] = [snappedf(fits[1], 0.01), snappedf(fits[2], 0.01)]
			var cells = p.get("cells")
			if typeof(cells) == TYPE_STRING and cells.length() > 0 and cells.length() <= GroundBlock.MAX_CELLS + 400:
				var rows: PackedStringArray = cells.split("/")
				var ok: bool = rows.size() <= 400
				for r in rows:
					if not ok:
						break
					ok = r.length() > 0 and r.length() <= 400 and r.length() == rows[0].length() and r.replace("0", "").replace("1", "") == ""
				if ok and cells.contains("0"):
					c["cells"] = cells
					c["cell"] = clampf(snappedf(_num(p.get("cell"), 0.25, 4.0, 1.0), 0.25), 0.25, 4.0)
		elif t == "building":   # (Sara, Nov 25: buildings you can walk into)
			if not p.get("kind") in HollowBuildings.KINDS:
				continue
			c["kind"] = p["kind"]
			if p["kind"] == "wet_street":   # (each mirrors the lights near it: so many a map. 120 is a first guess, Last Call has 29)
				wets += 1
				if wets > 120:
					continue
			if HollowBuildings.scalable(p["kind"]) and p.has("size"):
				var bsc := _vec(p.get("size"), PropLib.LifeSize.least_kind(p["kind"]), 10.0, Vector3.ONE)   # (a giant thing: down to a real one)
				if not bsc.is_equal_approx(Vector3.ONE):
					c["size"] = _scale_arr(bsc)   # resized (a scale on each axis)
			if p["kind"] == "lava_moat":
				var mrep := int(_num(p.get("repeat"), 1, MAX_REPEAT, 1))
				if mrep > 1:
					c["repeat"] = mrep   # sections end to end (a moat pulled longer, Dec 15)
			c["look"] = int(_num(p.get("look"), 0.0, 7.0 if p["kind"] == "sign_speed" or HollowBuildings.is_of(p["kind"], "NeonSigns") or HollowBuildings.is_of(p["kind"], "WellDonePieces") or p["kind"] in HollowBuildings.CURBS or p["kind"] in HollowBuildings.TREES or p["kind"] in HollowBuildings.PLAYGROUND or p["kind"] in HollowBuildings.LOGS or str(p["kind"]).begins_with("lamp_post_") or str(p["kind"]).begins_with("dc_") else 3.0, 0.0))   # (speed limits: 8; curbs: the 8 wear looks; trees: 8 seasons; logs: 8 woods)
			if (p["kind"] in HollowBuildings.CURBS or p["kind"] in HollowBuildings.PLAYGROUND or p["kind"] in HollowBuildings.RIDES or p["kind"] in ["disco_ball", "disco_ball_stand"]) and typeof(p.get("color")) == TYPE_STRING:
				c["color"] = _color(p.get("color"), "#ffffff")   # a curb's tint (Sara, Nov 28)
			if HollowBuildings.is_of(p["kind"], "Outhouse"):   # (more than four looks, and all of them: Dec 23)
				c["look"] = int(_num(p.get("look"), 0.0, HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0))
			if HollowBuildings.is_of(p["kind"], "DayPieces") and HollowBuildings.count_looks(p["kind"]) > 4:   # (the lawn signs, tables, garages: Dec 25)
				c["look"] = int(_num(p.get("look"), 0.0, HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0))
			if p["kind"] == "wd_opening":   # (the last two have the walk-in's door: Dec 27)
				c["look"] = int(_num(p.get("look"), 0.0, HollowBuildings.count_looks("wd_opening") - 1.0, 0.0))
			if HollowBuildings.is_of(p["kind"], "MuseumPieces"):   # (sixteen labels, eleven signs: Dec 25)
				c["look"] = int(_num(p.get("look"), 0.0, maxf(HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0), 0.0))
			if HollowBuildings.is_of(p["kind"], "FunfairPieces"):   # (sixteen canvas walls, seven stalls: Dec 26)
				c["look"] = int(_num(p.get("look"), 0.0, HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0))
			if HollowBuildings.is_of(p["kind"], "OfficePieces"):   # (eleven signs: Dec 26)
				c["look"] = int(_num(p.get("look"), 0.0, maxf(HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0), 0.0))
			if HollowBuildings.is_of(p["kind"], "HaloWorksPieces"):   # (seven rooms, twelve signs: Dec 26)
				c["look"] = int(_num(p.get("look"), 0.0, maxf(HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0), 0.0))
			if HollowBuildings.is_of(p["kind"], "ChoirPieces"):   # (Dec 26)
				c["look"] = int(_num(p.get("look"), 0.0, maxf(HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0), 0.0))
			if HollowBuildings.is_of(p["kind"], "LostPieces"):   # (thirteen signs, five umbrellas: Dec 26)
				c["look"] = int(_num(p.get("look"), 0.0, maxf(HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0), 0.0))
			if HollowBuildings.is_of(p["kind"], "Blankets"):   # its pattern, how it lies (Dec 27; blanket_props.gd)
				c["look"] = int(_num(p.get("look"), 0.0, HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0))
				HollowBuildings.Blankets.clean(p, c)
			if p["kind"] in HollowBuildings.PLANTS and HollowBuildings.count_looks(p["kind"]) > 0:   # (a flower's color: Dec 27; flower_colors.gd)
				c["look"] = int(_num(p.get("look"), 0.0, HollowBuildings.count_looks(p["kind"]) - 1.0, 0.0))
			if HollowBuildings.is_of(p["kind"], "Stickers"):   # its shape, color, words, picture (Dec 27; sticker_props.gd)
				HollowBuildings.Stickers.clean(p, c)
			if p["kind"] == "dance_floor":   # (its looks, White light the last, and how fast it changes: Dec 21)
				c["look"] = int(_num(p.get("look"), 0.0, HollowBuildings.DanceFloor.LOOKS.size() - 1.0, 0.0))
				var tempo := int(_num(p.get("tempo"), 0.0, HollowBuildings.DanceFloor.TEMPOS.size() - 1.0, HollowBuildings.DanceFloor.TEMPO))
				if tempo != HollowBuildings.DanceFloor.TEMPO:
					c["tempo"] = tempo
			_keep_bright(p, c)
			if PropLib.ChoirColors.clean(p.get("color")) != "" and PropLib.ChoirColors.label(p["kind"], int(c.get("look", 0))) != "":
				c["color"] = PropLib.ChoirColors.clean(p["color"])   # (the opera house: Dec 28; the signs: Dec 29; choir_colors.gd)
			if p["kind"] in HollowBuildings.RIDES and p.get("still", false) == true:
				c["still"] = true   # the ride stands still (Ted, Dec 10; rides.gd set_still)
			if p["kind"] in HollowBuildings.FOUNTAINS and p.get("dry", false) == true:
				c["dry"] = true   # the fountain is turned off (Ted, Dec 10; fountain.gd set_flowing)
			if HollowBuildings.is_of(p["kind"], "Firepit") and typeof(p.get("fire")) == TYPE_STRING and p["fire"] != "" and p["fire"] in HollowBuildings.PIT_FIRES:
				c["fire"] = p["fire"]   # a fire pit that is out, or lit from dusk to dawn (Dec 22; firepit.gd)
			if HollowBuildings.is_of(p["kind"], "HotTub") and (p.has("tub_lights") or p.has("tub_color") or p.has("tub_jets")):   # its lights, their color, its jets (Dec 25; hot_tub.gd)
				for tub: Array in [["tub_lights", HollowBuildings.HotTub.clean_lights(p.get("tub_lights"))], ["tub_color", HollowBuildings.HotTub.clean_color(p.get("tub_color"))], ["tub_jets", HollowBuildings.HotTub.clean_jets(p.get("tub_jets"))]]:
					if tub[1] != "":
						c[tub[0]] = tub[1]
			if p["kind"] == "resort_pool":   # without its bars, without its sign (Dec 25; resort_hotel_pool.gd)
				for off: String in ["no_bars", "no_sign"]:
					if typeof(p.get(off)) == TYPE_BOOL and p[off]:
						c[off] = true
			if p["kind"] == "darkhouse" and p.get("beam") == "flame":
				c["beam"] = "flame"   # the darkhouse spits flames, not darkness (Ted, Dec 15; darkhouse.gd set_beam)
			if p["kind"] == "darkhouse" and typeof(p.get("gloom")) == TYPE_BOOL and p["gloom"]:
				c["gloom"] = true   # it drinks the daylight round it (Ted, Dec 22; darkhouse_gloom.gd)
			if p["kind"] == "shop" and typeof(p.get("sign")) == TYPE_STRING:
				c["sign"] = HollowBuildings.clean_shop_sign(p["sign"])   # the shop's name ("" = a blank sign)
		elif t == "sidewalk":
			var ssz := _vec(p.get("size"), 0.3, 100.0, Vector3(2, 0.18, 6))
			c["size"] = _arr(Vector3(ssz.x, clampf(ssz.y, 0.05, 0.6), ssz.z))
		elif t == "window":
			var wsz := _vec(p.get("size"), 0.2, 12.0, Vector3(1, 1.4, 0.02))
			c["size"] = _arr(Vector3(wsz.x, wsz.y, 0.02))
			c["look"] = int(_num(p.get("look"), 0.0, 4.0, 0.0))
		elif t == "effect":   # (Ted, Nov 29: placeable fireflies, sparkles, fireworks... map_fx.gd)
			effects += 1
			if effects > MapFx.MAX_PER_MAP:
				continue
			c["kind"] = str(p.get("kind")) if typeof(p.get("kind")) == TYPE_STRING and MapFx.KINDS.has(p.get("kind")) else "sparkles"
			var fx_scale := snappedf(_num(p.get("scale"), MapFx.MIN_SIZE, MapFx.MAX_SIZE, 1.0), 0.05)
			if not is_equal_approx(fx_scale, 1.0):
				c["scale"] = fx_scale
			var fx_amount := snappedf(_num(p.get("amount"), MapFx.MIN_AMOUNT, MapFx.MAX_AMOUNT, 1.0), 0.05)
			if not is_equal_approx(fx_amount, 1.0):
				c["amount"] = fx_amount
			# (up to three colours of the mapper's own, each on its own; one left out is the effect's own. Any
			# colour counts: white used to mean "none", and ended the list)
			for ck in ["color", "color2", "color3"]:
				if typeof(p.get(ck)) == TYPE_STRING and Color.html_is_valid(p.get(ck)):
					c[ck] = _color(p.get(ck), "#ffffff")
			if p.get("night_only") == true and MapFx.has_night_only(c["kind"]):
				c["night_only"] = true   # (S7: goes off only after dark)
			if MapFx.flat({"flat": p.get("flat"), "kind": c["kind"]}):
				c["flat"] = true   # (Dec 26: on the side of a hedge, not in the round about it)
		elif t == "portal":   # (Ted, Nov 28: teleporters. portal.gd says what each of these means)
			c["radius"] = snappedf(_num(p.get("radius"), 0.5, 4.0, 1.2), 0.05)
			c["channel"] = int(_num(p.get("channel"), 1.0, 50.0, 1.0))
			c["way"] = int(_num(p.get("way"), 0.0, 2.0, 0.0))
			c["color"] = _color(p.get("color"), "#8a5cff")
		elif t in ["ice", "water"]:
			var isz := _vec(p.get("size"), 0.5, 100.0 if t == "ice" else 4000.0, Vector3(4, 0.06, 4))   # (a sea out to the horizon is one sheet: The Last Resort)
			c["size"] = _arr(Vector3(isz.x, 0.06, isz.z))   # a slippery (or wet) sheet: always thin
			if t == "ice" and typeof(p.get("oval")) == TYPE_BOOL and p["oval"]:
				c["oval"] = true   # round, or longer one way: a pond's ice (Dec 23)
			if t == "water":
				WaterSheet.clean(p, c)   # "flow" completely still (-1), rippling (0) .. a roaring river (10); "depth", "wade", "bare" (water_deep.gd)
			GroundBlock.Outline.clean(p, c)
		elif t in ["bouncy", "bouncy_once", "bouncy_super"]:
			var pad_look := int(_num(p.get("look"), 0.0, {"bouncy": 7.0, "bouncy_once": 8.0, "bouncy_super": 11.0}[t], 0.0))
			if pad_look > 0:
				c["look"] = pad_look   # its colour (bouncy.gd SKINS)
		elif t == "light":
			c["color"] = _color(p.get("color"), "#ffd9a0")
			c["range"] = snappedf(_num(p.get("range"), 1.0, 40.0, 8.0), 0.1)
			c["energy"] = snappedf(_num(p.get("energy"), 0.1, 8.0, 1.5), 0.05)
			if p.get("spot", false) == true:
				c["spot"] = true   # a spotlight: shines one way (its rotation), in a cone this wide
				c["angle"] = snappedf(_num(p.get("angle"), 5.0, 85.0, 35.0), 0.5)
			if p.get("always", false) == true:
				c["always"] = true   # on all the time (otherwise it comes on at dusk and goes off at dawn)
			var fl := snappedf(_num(p.get("flicker"), 0.0, 20.0, 0.0), 0.1)
			if fl > 0.0:
				c["flicker"] = fl    # flickers this many times a second
		elif t == "model":
			if typeof(p.get("model")) != TYPE_STRING or not Models.has(p["model"]):
				continue
			c["model"] = p["model"]
			var sc := _vec(p.get("size"), 0.1, 10.0, Vector3.ONE)
			if sc != Vector3.ONE:
				c["size"] = _scale_arr(sc)
			var rep := int(_num(p.get("repeat"), 1, MAX_REPEAT, 1))
			if rep > 1:
				c["repeat"] = rep   # copies end to end (a wall dragged longer)
			if Models.entry(c["model"]).get("extra", "") == "flicker" and typeof(p.get("flicker")) in [TYPE_INT, TYPE_FLOAT]:
				var fs := int(_num(p.get("flicker"), 1, 10, 10))
				if fs < 10:
					c["flicker"] = fs   # a flickering street light's speed, 1 slow .. 10 (RL 27 note 7)
			_keep_bright(p, c)
			if p.get("lights", false) == true and Models.is_car(c["model"]):
				c["lights"] = true   # headlights and tail lights on
			if PropLib.ChoirColors.has_model(c["model"]):   # (the medieval signs: white is a color too, and what is none leaves them as they come: Dec 29)
				if PropLib.ChoirColors.clean(p.get("color")) != "":
					c["color"] = PropLib.ChoirColors.clean(p["color"])
			elif typeof(p.get("color")) == TYPE_STRING:
				c["color"] = _color(p.get("color"), "#b03030" if Models.is_rug(c["model"]) else "#ffffff")   # (rugs: recolor; the rest: tint)
			var look := int(_num(p.get("look"), 0, LOOKS - 1, 0))
			if look > 0:
				c["look"] = look   # weathered (0), clean, mossy, charred... (models.gd LOOK_NAMES)
			var nstyles: int = Models.count_styles(c["model"])
			if nstyles > 0:
				var style := int(_num(p.get("style"), 0, nstyles - 1, 0))
				if style > 0:
					c["style"] = style   # a rug's pattern or a vehicle's paint (0: as it comes)
				if Models.is_rug(c["model"]) and typeof(p.get("fringe")) == TYPE_BOOL and p["fringe"] == false:
					c["fringe"] = false   # a rug with no fringe
			if Models.TownFronts.is_shop(c["model"]):
				var TF = Models.TownFronts
				if p.has("hours"):
					c["hours"] = int(_num(p.get("hours"), 0, TF.HOURS.size() - 1, TF.default_hours(c["model"])))   # the door's card
				if typeof(p.get("sign")) == TYPE_STRING:
					c["sign"] = TF.clean_sign(p["sign"])   # the window's words ("" = none)
				var lt := int(_num(p.get("letters"), 0, TF.LETTERS.size() - 1, 0))
				if lt > 0:
					c["letters"] = lt   # how they're lettered
			if Models.TownFronts.is_town(c["model"]):
				if p.get("broken", false) == true:
					c["broken"] = true   # some of its windows smashed or cracked (town_windows.gd)
				if p.get("lit", false) == true:
					c["lit"] = true   # lights on in some of its windows at night
				var ins := int(_num(p.get("inside"), 0, Models.TownFronts.TownWindows.INSIDES.size() - 1, 0))
				if ins > 0:
					c["inside"] = ins   # what is seen through its windows (bookstore, deli...: town_windows.gd INSIDES)
			if Models.is_car(c["model"]) and typeof(p.get("plate")) == TYPE_STRING:
				var VH = load("res://scripts/vehicles.gd")
				if VH.has_plate(c["model"]):
					var pl: String = VH.clean_plate(p["plate"])
					if pl != "":
						c["plate"] = pl   # its number plate's words (Sara, Dec 13; "" = its own)
			if str(c["model"]).begins_with("city/trafficlight") and typeof(p.get("streets")) == TYPE_STRING:
				var ss: String = Models.TownFronts.clean_streets(p["streets"])
				if ss != "":
					c["streets"] = ss   # the two street names on its signs ("a|b")
			var rep2 := int(_num(p.get("repeat2"), 1, MAX_REPEAT, 1))
			if rep2 > 1 and Models.is_flat(c["model"]):
				c["repeat2"] = mini(rep2, MAX_GRID / maxi(rep, 1))   # and side by side (a floor pulled out)
		elif t == "prop":
			if typeof(p.get("prop")) == TYPE_STRING and "#" in p["prop"]:   # ("jack_o_lantern_grin#1": the palette once offered
				p = p.duplicate()                                            # a map's lit copies as props of their own, Dec 21)
				p["prop"] = p["prop"].get_slice("#", 0)
			if not PropLib.TYPES.has(p.get("prop")):
				continue
			c["prop"] = p["prop"]
			var psc := PropLib.snap_scale(_num(p.get("scale"), PropLib.scale_min(c["prop"]), PropLib.SCALE_MAX, 1.0), c["prop"])
			if not is_equal_approx(psc, 1.0):
				c["scale"] = psc   # sized evenly (PropLib.scaled)
			var st := int(_num(p.get("state"), 0.0, float(PropLib.PropAnims.state_count(c["prop"]) - 1), 0.0))
			if st > 0:
				c["state"] = st   # how an animated prop starts the round (lit, open...)
			if typeof(p.get("hp")) in [TYPE_INT, TYPE_FLOAT] and int(p["hp"]) > 0:
				c["hp"] = clampi(int(p["hp"]), PropLib.HP_MIN, PropLib.HP_MAX)   # health set by hand (Ted, Dec 2)
			if typeof(p.get("fixed")) == TYPE_BOOL and p["fixed"]:
				c["fixed"] = true        # nothing shoves it (Ted, Nov 27)
			if typeof(p.get("no_possess")) == TYPE_BOOL and p["no_possess"]:
				c["no_possess"] = true   # (from when a demon could take the real prop over, up to v0.26: does nothing now, but a map keeps it)
			if typeof(p.get("no_copy")) == TYPE_BOOL and p["no_copy"]:
				c["no_copy"] = true   # demons can't change into it (copy its look; Sara, Dec 13)
			var dg := int(_num(p.get("deal"), 0.0, float(MapDeal.GROUPS), 0.0))
			if dg > 0:
				c["deal"] = dg   # swaps places with the others of its group each round (map_deal.gd)
				var ds := snappedf(_num(p.get("stray"), 0.0, MapDeal.STRAY, 0.0), 0.01)
				if ds > 0.0:
					c["stray"] = ds
			if PropLib.colourable(c["prop"]) and typeof(p.get("color")) == TYPE_STRING and Color.html_is_valid(p["color"]):
				c["color"] = p["color"]   # a potion's brew (Ted, Dec 9)
			if c["prop"] == PropLib.PAINTING:   # a painting's size, frame and picture (Dec 21): kept only when not the default
				var pc: Array = PropLib.Paintings.choices({"canvas": int(_num(p.get("canvas"), 0.0, 99.0, PropLib.Paintings.DEF_CANVAS)),
						"frame": int(_num(p.get("frame"), 0.0, 99.0, PropLib.Paintings.DEF_FRAME)), "picture": int(_num(p.get("picture"), 0.0, 999.0, PropLib.Paintings.DEF_PICTURE))})
				for ki in 3:
					if pc[ki] != [PropLib.Paintings.DEF_CANVAS, PropLib.Paintings.DEF_FRAME, PropLib.Paintings.DEF_PICTURE][ki]:
						c[PropLib.Paintings.KEYS[ki]] = pc[ki]
		elif t == "shrine":
			shrines += 1
			if shrines > 1:
				continue   # one shrine per map, at most
		m["pieces"].append(c)
	# Every map needs somewhere for each side to start.
	var has := func(kind): return m["pieces"].any(func(q): return q["type"] == kind)
	if not has.call("angel_spawn"):
		var start: Vector2 = MapEdge.of(m).pull_in(Vector2(0, -m["size"] + 4.0), 4.0)   # (a square map: just that)
		m["pieces"].append({"type": "angel_spawn", "pos": [snappedf(start.x, 0.001), 0.1, snappedf(start.y, 0.001)]})
	if not has.call("demon_spawn"):
		m["pieces"].append({"type": "demon_spawn", "pos": [0, 0.1, 0]})
	return m


# How many walk-through clouds these pieces hold (not counting the one with this id).
static func clouds_in(pieces: Array, but := "") -> int:
	var n := 0
	for p: Dictionary in pieces:
		if GroundBlock.is_cloud(p) and (but == "" or str(p.get("id", "")) != but):
			n += 1
	return n


# One piece, checked the same way a loaded map's pieces are. {} if it isn't a valid piece.
static func clean_piece(p) -> Dictionary:
	if typeof(p) != TYPE_DICTIONARY:
		return {}
	var m := clean({"pieces": [p]})
	for q in m["pieces"]:
		if q["type"] == p.get("type") and q.get("id", "") == _id(p.get("id")):
			return q
	return {}


# "" while a map's play area is a good size, else what to tell whoever is building it.
static func too_big(half: float) -> String:
	if half <= BIG_HALF:
		return ""
	return "This map is %d m across. Over %d m makes for long, empty rounds: try a smaller Size." % [roundi(half * 2.0), roundi(BIG_HALF * 2.0)]


const SETTING_KEYS := ["name", "author", "size", "ceiling", "ground_color", "wall_color", "random_props", "time", "weather", "snowed", "mood", "sky", "cycle", "backdrop", "terrain", "outline"]
const TIMES := ["day", "dusk", "night"]
const WEATHERS := ["clear", "sunny_cloudy", "cloudy", "fog", "snow", "rain"]
const SKIES := ["gold_morning", "high_noon"]   # (bright_days.gd has their colors and names)
const BACKDROPS := ["none", "hills", "ocean", "mountains", "city", "rainbow", "island", "hellscape", "battleground", "ash_day", "lava_swamp", "haven"]   # (backdrop.gd; new kinds go last)
const CYCLES := [0, 5, 10, 20, 30]    # minutes for a whole day/night cycle (0: off)
const LOOKS := 8                      # a structure's look: models.gd LOOK_NAMES


# One map setting, checked. null if the key isn't a setting.
static func clean_setting(key, value):
	if not key in SETTING_KEYS:
		return null
	if key == "snowed":   # (clean() keeps it with the weather it goes with)
		return typeof(value) == TYPE_BOOL and value
	if key == "sky":
		return value if typeof(value) == TYPE_STRING and value in SKIES else ""   # ("": the usual sky)
	if key == "mood":
		return value if load("res://scripts/map_moods.gd").has(value) else ""   # ("": the game's own light)
	return clean({key: value, "pieces": []}).get(key, [])   # ([]: no outline, a square map)


# A piece's id (for building together online): up to 24 letters, digits, - and _. Anything else: no id.
static func _id(v) -> String:
	if typeof(v) != TYPE_STRING or v.length() == 0 or v.length() > 24:
		return ""
	for ch in v:
		if not ((ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "-" or ch == "_"):
			return ""
	return v


# Gives every piece a unique id (keeping the ones it has), so pieces can be named in edits sent online.
static func ensure_ids(map: Dictionary, prefix := "m") -> void:
	var seen := {}
	var n := 0
	for p in map["pieces"]:
		var pid: String = p.get("id", "")
		while pid == "" or seen.has(pid):
			n += 1
			pid = "%s%d" % [prefix, n]
		p["id"] = pid
		seen[pid] = true


static func _arr(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


# A structure's scale, kept finer than a position (Sara, Dec 7: Creative sizes structures in meters, and a 9 m road
# piece set to 2 m needs more than three places to come out at 2 m). Older maps' three-place scales are unchanged.
static func _scale_arr(v: Vector3) -> Array:
	return [r5(v.x), r5(v.y), r5(v.z)]


# Five places, landing exactly on 1.5 (snappedf(1.5, 0.00001) gives 1.5000000000000002).
static func r5(x: float) -> float:
	return roundf(x * 100000.0) / 100000.0


static func vec(a) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func rot_rad(piece: Dictionary) -> Vector3:
	var r: Array = piece.get("rot", [0, 0, 0])
	return Vector3(deg_to_rad(r[0]), deg_to_rad(r[1]), deg_to_rad(r[2]))


# A fingerprint, so a joiner can tell they built exactly the host's map.
static func fingerprint(map: Dictionary) -> String:
	return to_text(map).md5_text()
