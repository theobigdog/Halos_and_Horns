# Halo Works: the factory where halos are made, all indoors, 54 x 45 m, on a sunny morning. Writes the map file; "-- --ship" writes
# maps/halo_works.json, "--rough" leaves the clutter out (tools/previews/halo_works_rough.json).
#   godot --headless --path . -s res://tools/new_maps/halo_works.gd [-- --ship]
# North is -z. In the middle the press hall, 26 x 26 m and 11 m high, with the Great Press, belt 1 round it and a catwalk all round at
# 4 m. West of it foundry (dark, lit by its pots) and stores, east polishing and quality control; south packing between the lockers (the
# angels' start) and the rejects (the demons'). Every room has two ways in or more.
# Belts: 1 round the press; 2 from the stores through the hall to quality control; 3 from quality control to the rejects. Both teams fit through
# their openings standing, wherever on the belt they are. Hatches: foundry to stores for both teams; vents from polishing to quality control, from
# there to the rejects (beside belt 3) and from the lockers to packing, and the crawl under the press, for demons only.
# The sun is always 30 degrees off south (graphics.gd): it comes in at the south and east windows, and over packing's roof onto the press.
# Rooms are shells of halo_works_pieces.gd (_shell); every wall between two rooms has a side of its own in each. Floor at 0.02.
# halo_works_cut is the same map without its ceilings and upper walls, for a look from above. Every place and number is a first guess.
# Not used by the game.
extends SceneTree

const F := 0.02                  # top of every floor
const UP := 4.0                  # the catwalk, over the floor
const HALL := 0                  # halo_works_room.gd ROOMS
const FOUNDRY := 1
const WORKSHOP := 2
const STORES := 3
const PACKING := 4
const LOCKERS := 5
const REJECTS := 6
const WARM := "#ffdcae"
const PALE := "#fff1dc"
const GLOW := "#ff9a3c"          # the foundry's pots
const PRESS := 9                 # links: the press's lever, the belts' (1 to 3), then the rooms' lamps from 11 on
const PRESS_AT := Vector2(0.0, -13.2)
const PropLib = preload("res://scripts/prop_library.gd")
const Racks = preload("res://scripts/well_done_shapes.gd")   # rack_tops: how high its shelves are

var k: RefCounted
var wires := 10
var gaps := []                   # openings: [along x?, the line, its middle on it, how wide the piece is, what]
var missing := []                # props of the factory's own that are not in the library yet: left out
var Room: GDScript = load("res://scripts/halo_works_room.gd")
var Things: GDScript = load("res://scripts/halo_works_things.gd")
var Belt: GDScript = load("res://scripts/conveyor_belt.gd")


func _initialize() -> void:
	for id: String in ["halo_stack", "halo_box", "halo_blank"]:
		if not PropLib.TYPES.has(id):
			missing.append(id)
			print("no prop '%s' yet: left out" % id)
	k = load("res://tools/new_maps/kit.gd").new("Halo Works", 27.7, 7, {"time": "day", "weather": "clear", "backdrop": "island", "mood": "morning_shift",
			"ceiling": 14, "ground_color": "#8b8478", "wall_color": "#cfc4ae"})
	k.floors = func(_x: float, _z: float) -> float: return F
	_plan()
	_hall()
	_foundry()
	_polishing()
	_stores()
	_quality()
	_lockers()
	_packing()
	_rejects()
	if not "--rough" in OS.get_cmdline_user_args():
		_clutter()
	k.shrine(20.6, -15.4, 0.03)   # (the middle of polishing, the room farthest from both starts)
	# what stands on something comes before what it stands on: whoever goes through the list and takes a table over finds what was on it still there
	var loose: Array = k.pieces.filter(func(p: Dictionary) -> bool: return p["type"] == "prop")
	var high := {}
	for p: Dictionary in loose:
		high[p["pos"][1]] = high.get(p["pos"][1], []) + [p]
	var levels := high.keys()
	levels.sort()
	k.pieces = k.pieces.filter(func(p: Dictionary) -> bool: return p["type"] != "prop")
	for i in range(levels.size() - 1, -1, -1):
		k.pieces.append_array(high[levels[i]])
	k.finished = true
	var args := OS.get_cmdline_user_args()
	var file := "halo_works_rough" if "--rough" in args else "halo_works"
	k.save(file)
	if not "--ship" in args and not Array(args).any(func(a: String) -> bool: return a.begins_with("--out=")):
		_cut(file + "_cut")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


func _cut(file: String) -> void:
	k.pieces = k.pieces.filter(func(p: Dictionary) -> bool:
		return not p.get("kind", "") in ["hw_ceiling", "hw_catwalk", "hw_stair", "hw_rail", "hw_sign"] and not (str(p.get("kind", "")).begins_with("hw_") and float(p["pos"][1]) > 3.0)).duplicate(true)
	for p: Dictionary in k.pieces:   # (walls down to a man's height and a half; a wall with windows as a plain one)
		if p.get("kind", "") == "hw_window":
			p["kind"] = "hw_wall"
		if p.get("kind", "") in ["hw_wall", "hw_door", "hw_hatch", "hw_vent", "hw_belt", "hw_belt_low"]:
			p["size"][1] = minf(p["size"][1], 0.97)
	k.said = []
	k.save(file)


# --- the shell

# An opening in the line between two rooms: `clear` m wide. along x: the line runs along x at z = `line`.
func _gap(along_x: bool, line: float, mid: float, what := "door", clear := 2.4) -> void:
	gaps.append([along_x, line, mid, {"door": clear + 1.2, "hatch": 2.4, "vent": 1.5, "belt": 6.0 if along_x == false else 6.4}[what], what])
	if what == "belt":   # (the belt itself speaks for its floor)
		return
	clear = {"door": clear, "hatch": 1.1, "vent": 0.55}[what]
	var deep := 3.2 if what == "door" else 2.4
	k.take(mid if along_x else line, line if along_x else mid, clear + 0.3 if along_x else deep, deep if along_x else clear + 0.3, 0.0, "a doorway" if what == "door" else "a " + what)


# One side of a room: from a to b along its line, facing `yaw`, h high from y up, its openings cut. fill: what the rest of it is.
func _side(along_x: bool, line: float, a: float, b: float, yaw: float, h: float, room: int, fill := "wall") -> void:
	var q := gaps.filter(func(g: Array) -> bool: return g[0] == along_x and absf(float(g[1]) - line) < 0.01 and float(g[2]) > a and float(g[2]) < b)
	q.sort_custom(func(l: Array, r: Array) -> bool: return l[2] < r[2])
	var at := a
	for g: Array in q:
		var g0: float = float(g[2]) - float(g[3]) * 0.5
		if g0 < at - 0.01 or g0 + float(g[3]) > b + 0.01:
			k.said.append("an opening at %.1f on line %.1f does not fit between %.1f and %.1f" % [g[2], line, at, b])
		if g0 - at > 0.05:
			_wall(fill, along_x, line, (at + g0) * 0.5, g0 - at, yaw, h, room)
		_wall(str(g[4]), along_x, line, g[2], g[3], yaw, h, room)
		at = g0 + float(g[3])
	if b - at > 0.05:
		_wall(fill, along_x, line, (at + b) * 0.5, b - at, yaw, h, room)


func _wall(what: String, along_x: bool, line: float, mid: float, long: float, yaw: float, h: float, room: int, y := 0.0) -> void:
	var out: float = {0.0: 1.0, 180.0: -1.0, 90.0: 1.0, 270.0: -1.0}[yaw] * 0.08
	var unit := 6.0 if "belt" in what else 3.0
	var more := {"loose": true, "look": room, "size": [snappedf(long / unit, 0.0001), snappedf(h / 3.0, 0.0001), 1.0]}
	if y > 0.0:
		more["y"] = y
	k.b("hw_" + what, mid if along_x else line + out, line + out if along_x else mid, yaw, more)
	if what in ["wall", "window"] and y == 0.0:
		k.take(mid if along_x else line, line if along_x else mid, long if along_x else 0.34, 0.34 if along_x else long, 0.0, "a wall")


const LESS := 0.004   # m the walls along z are lower than those along x, so that their tops aren't in one plane at a room's corners

# A room: four sides and its ceiling at h. sides: what each of the four is made of (north, south, west, east).
func _shell(x0: float, z0: float, x1: float, z1: float, h: float, room: int, sides: Array, color := WARM, lamps := [8.0, 1.2, 0.6]) -> void:
	var hh: float = h + float(Room.UP[1]) + 0.1
	_side(true, z0, x0, x1, 0.0, hh, room, sides[0])
	_side(true, z1, x0, x1, 180.0, hh, room, sides[1])
	_side(false, x0, z0, z1, 90.0, hh - LESS, room, sides[2])
	_side(false, x1, z0, z1, 270.0, hh - LESS, room, sides[3])
	_top(x0, z0, x1, z1, h, 1, color, lamps)


func _top(x0: float, z0: float, x1: float, z1: float, h: float, look: int, color: String, lamps: Array, start := "") -> void:
	var mid := Vector2(x0 + x1, z0 + z1) * 0.5
	# (1 cm short of the walls' outer sides all round: its edge isn't in one plane with their ends)
	k.b("hw_ceiling", mid.x, mid.y, 0, {"loose": true, "look": look, "y": h, "size": [snappedf((x1 - x0 - 0.02) / 3.0, 0.0001), 1.0, snappedf((z1 - z0 - 0.02) / 3.0, 0.0001)]})
	var from: int = k.pieces.size()
	for p: Vector2 in Room.ceiling_lamps(x1 - x0, z1 - z0, look):
		_beam(Vector3(mid.x + p.x, F + h - float(Room.DROP[look]) - 0.05, mid.y + p.y), Vector3(mid.x + p.x, 0.0, mid.y + p.y), color, 62.0, lamps[0], lamps[1])
	wires += 1
	for i in range(from, k.pieces.size()):   # (on the room's switch; what the walls give back is not, so an unlit room is never a black one)
		k.pieces[i]["power"] = wires
		if start != "":
			k.pieces[i]["power_start"] = start
	k.light(mid.x, F + h * 0.55, mid.y, color, maxf(x1 - x0, z1 - z0) * 0.62, lamps[2])


# A spotlight at `from` on `to`: light where it is wanted, none on the ceiling and none through a wall into the next room.
func _beam(from: Vector3, to: Vector3, color: String, angle: float, reach: float, energy: float) -> void:
	var d := (to - from).normalized()
	k.pieces.append({"type": "light", "pos": k._at(from.x, from.y, from.z), "rot": [snappedf(rad_to_deg(asin(d.y)), 0.1), snappedf(rad_to_deg(atan2(-d.x, -d.z)), 0.1) if absf(d.y) < 0.999 else 0.0, 0],
			"color": color, "range": reach, "energy": energy, "spot": true, "angle": angle, "always": true})


# A wall switch on link n, on the wall line there, facing `yaw`.
func _switch(n: int, x: float, z: float, yaw: float) -> void:
	k.b("power_lever_wall_modern", x, z, yaw, {"loose": true, "y": 1.1, "power": n})
	k.take(x, z, 0.5, 0.5, 0.0, "a switch")


func _sign(look: int, x: float, y: float, z: float, yaw: float) -> void:
	if look == 10:   # (a plate that hangs over the dado's rail: just clear of its face)
		x += sin(deg_to_rad(yaw)) * 0.005
		z += cos(deg_to_rad(yaw)) * 0.005
	k.b("hw_sign", snappedf(x, 0.001), snappedf(z, 0.001), yaw, {"loose": true, "look": look, "y": y})


func P(id: String, x: float, z: float, yaw := -1.0, y := 0.0, more := {}) -> void:
	if not "--rough" in OS.get_cmdline_user_args() and not id in missing:
		k.prop(id, x, z, yaw, y, more)


# A thing that belongs in the rough map too: it is what the room is about.
func S(id: String, x: float, z: float, yaw := 0.0, y := 0.0, more := {}) -> void:
	k.prop(id, x, z, yaw, y, more)


func B(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	var q := {"loose": true}
	q.merge(more, true)
	k.b(kind, x, z, yaw, q)
	if float(more.get("y", 0.0)) < 1.0:
		var s: Vector3 = k.HB.size(kind) * (k.MapData.vec(more["size"]) if more.has("size") else Vector3.ONE)
		k.take(x, z, s.x, s.z, yaw, kind)


# A belt round `mid`: its straight run and the bend at each end, measured to the middle of the lane; all of it 0.8 m wider on every side.
func _belt(mid: Vector2, run: float, bend: float, yaw: float, link: int, look := 0) -> void:
	var s: Vector3 = Belt.size()
	var w := Vector2(run + 2.0 * (bend + 0.8), 2.0 * (bend + 0.8))
	k.b("conveyor_belt", mid.x, mid.y, yaw, {"loose": true, "look": look, "power": link, "size": [snappedf(w.x / s.x, 0.0001), 1.0, snappedf(w.y / s.z, 0.0001)]})
	if bend > 2.0:   # (what stands inside a wide one has its own place)
		for sg: float in [-1.0, 1.0]:
			k.take(mid.x, mid.y + sg * bend, w.x, 1.7, 0.0, "a belt")
			k.take(mid.x + sg * (run * 0.5 + bend), mid.y, 1.7, w.y, 0.0, "a belt")
	else:
		k.take(mid.x, mid.y, w.x + 0.2, w.y + 0.2, yaw, "a belt")


func _plan() -> void:
	_gap(false, -13.0, -17.0)                 # foundry, hall
	_gap(false, 13.0, -17.0)                  # hall, polishing
	_gap(true, 3.0, -7.0)                     # hall, packing
	_gap(true, 3.0, 7.0)
	_gap(true, -8.0, -17.0)                   # foundry, stores
	_gap(true, -8.0, 17.0)                    # polishing, quality control
	_gap(false, -13.0, 5.5)                   # stores, packing
	_gap(false, 13.0, 5.5)                    # quality control, packing
	_gap(true, 8.0, -17.0)                    # stores, lockers
	_gap(true, 8.0, 16.0)                     # quality control, rejects
	_gap(false, -13.0, 15.0)                  # lockers, packing
	_gap(false, 13.0, 18.0)                   # rejects, packing
	_gap(false, -13.0, -1.6, "belt")          # belt 2
	_gap(false, 13.0, -1.6, "belt")
	_gap(true, 8.0, 21.0, "belt")             # belt 3
	_gap(true, 8.0, 25.7, "vent")             # ...and beside it, quality control to the rejects: demons
	_gap(true, -8.0, -24.5, "hatch")          # foundry, stores: both teams
	_gap(true, -8.0, 24.5, "vent")            # polishing, quality control: demons
	_gap(false, -13.0, 19.6, "vent")          # lockers, packing: demons
	# the press hall: its walls in stretches one on another, windows in the top one, and one tall row of them north
	var top: float = 11.0 + float(Room.UP[0]) + 0.1
	_wall("window", true, -23.0, 0.0, 26.0, 0.0, top, HALL)
	_side(true, 3.0, -13.0, 13.0, 180.0, UP, HALL)
	_side(false, -13.0, -23.0, 3.0, 90.0, UP, HALL)
	_side(false, 13.0, -23.0, 3.0, 270.0, UP, HALL)
	_wall("arcade", true, 3.0, 0.0, 26.0, 180.0, 2.9, HALL, UP)
	_wall("window", true, 3.0, 0.0, 26.0, 180.0, top - 6.9, HALL, 6.9)
	for sg: float in [-1.0, 1.0]:
		var yaw := 90.0 if sg < 0.0 else 270.0
		_wall("wall", false, sg * 13.0, -10.0, 26.0, yaw, 2.9, HALL, UP)
		_wall("window", false, sg * 13.0, -10.0, 26.0, yaw, top - 6.9, HALL, 6.9)
	_top(-13, -23, 13, 3, 11.0, 0, WARM, [12.5, 1.6, 0.55], "off")
	# packing: under the arcade its north side is a stretch of its own
	_side(true, 3.0, -13.0, 13.0, 0.0, UP, PACKING)
	_wall("arcade", true, 3.0, 0.0, 26.0, 0.0, 2.9, PACKING, UP)
	_wall("window", true, 22.0, -7.75, 10.5, 180.0, 6.9, PACKING)
	_wall("wall", true, 22.0, 0.0, 5.0, 180.0, 6.9, PACKING)
	_wall("window", true, 22.0, 7.75, 10.5, 180.0, 6.9, PACKING)
	_side(false, -13.0, 3.0, 22.0, 90.0, 6.9 - LESS, PACKING)
	_side(false, 13.0, 3.0, 22.0, 270.0, 6.9 - LESS, PACKING)
	_top(-13, 3, 13, 22, 6.5, 1, WARM, [9.0, 1.1, 0.5], "off")
	_shell(-27, -23, -13, -8, 6.4, FOUNDRY, ["wall", "wall", "wall", "wall"], "#ffc38a", [8.5, 0.6, 0.22])   # (the dark room, lit by its gold)
	_shell(13, -23, 27, -8, 5.0, WORKSHOP, ["window", "wall", "wall", "window"], PALE, [8.0, 1.0, 0.5])
	_shell(-27, -8, -13, 8, 5.0, STORES, ["wall", "wall", "window", "wall"], WARM, [8.0, 1.2, 0.55])
	_shell(13, -8, 27, 8, 5.0, WORKSHOP, ["wall", "wall", "wall", "window"], PALE, [8.0, 1.0, 0.5])
	_shell(-27, 8, -13, 22, 4.0, LOCKERS, ["wall", "window", "window", "wall"], WARM, [7.0, 1.1, 0.5])
	_shell(13, 8, 27, 22, 4.0, REJECTS, ["wall", "window", "wall", "window"], WARM, [7.0, 1.0, 0.45])
	# the rooms' switches, each beside a doorway: links 11 to 18 in the order above
	var n := 10
	for e: Array in [[4.6, 2.835, 180], [-12.835, 7.9, 90], [-13.165, -14.8, 270], [13.165, -14.8, 90], [-14.6, -7.835, 0], [14.6, -7.835, 0], [-14.6, 8.165, 0], [13.165, 15.8, 90]]:
		n += 1
		_switch(n, e[0], e[1], e[2])
	# floors
	k.g("marble", 0, -10, 26, 26, {"y": F - 0.1, "thick": 0.1, "style": 1})
	k.g("concrete", 0, 12.5, 26, 19, {"y": F - 0.1, "thick": 0.1})
	k.g("paving", -20, -15.5, 14, 15, {"y": F - 0.1, "thick": 0.1})
	k.g("marble", 20, -15.5, 14, 15, {"y": F - 0.1, "thick": 0.1, "style": 1})
	k.g("concrete", -20, 0, 14, 16, {"y": F - 0.1, "thick": 0.1})
	k.g("marble", 20, 0, 14, 16, {"y": F - 0.1, "thick": 0.1, "style": 1})
	k.g("marble", -20, 15, 14, 14, {"y": F - 0.1, "thick": 0.1, "style": 5})
	k.g("concrete", 20, 15, 14, 14, {"y": F - 0.1, "thick": 0.1})


# --- the rooms

func _hall() -> void:
	B("hw_press", PRESS_AT.x, PRESS_AT.y, 0, {"power": PRESS})
	k.light(PRESS_AT.x, F + 3.2, PRESS_AT.y, GLOW, 4.0, 1.2)   # (on the die, from the lamps over it)
	_belt(PRESS_AT, 6.0, 4.0, 0.0, 1)
	_belt(Vector2(0, -1.6), 36.0, 1.0, 0.0, 2)
	_belt(Vector2(21, 8), 5.4, 1.0, 90.0, 3)
	# the catwalk: north and south between the corners, then the sides, open where a stair or a bridge arrives. (A stretch has its brackets at its
	# ends and every 3 m or so: it is cut either side of a doorway, so that none of them comes down through the name over it.)
	var y := UP - 0.3
	for e: Array in [[0.0, -21.85, 21.6, 2.1, 0, 1], [0.0, 1.85, 10.8, 2.1, 180, 1], [-7.0, 1.85, 3.2, 2.1, 180, 1], [7.0, 1.85, 3.2, 2.1, 180, 1], [-9.7, 1.85, 2.2, 2.1, 180, 1], [9.7, 1.85, 2.2, 2.1, 180, 1],
			[-11.85, -21.85, 2.1, 2.1, 0, 2], [11.85, -21.85, 2.1, 2.1, 0, 2], [-11.85, 1.85, 2.1, 2.1, 0, 2], [11.85, 1.85, 2.1, 2.1, 0, 2],
			[-11.85, -1.55, 4.7, 2.1, 90, 1], [-11.85, -7.0, 6.2, 2.1, 90, 1], [-11.85, -10.85, 1.5, 2.1, 90, 2], [-11.85, -12.05, 0.9, 2.1, 90, 1], [-11.85, -13.2, 1.4, 2.1, 90, 2], [-11.85, -16.15, 4.5, 2.1, 90, 1], [-11.85, -19.6, 2.4, 2.1, 90, 1],
			[11.85, -19.65, 2.3, 2.1, 270, 1], [11.85, -17.1, 2.8, 2.1, 270, 1], [11.85, -14.1, 3.2, 2.1, 270, 2], [11.85, -1.55, 4.7, 2.1, 270, 1], [11.85, -8.2, 8.6, 2.1, 270, 1],
			[-7.1, -13.2, 7.4, 1.4, 0, 0], [7.1, -13.2, 7.4, 1.4, 0, 0]]:
		if e[1] == 1.85:   # (up to the wall and not into it: under the arcade one sees the wall's top)
			e[1] = 1.821
			e[3] = 2.042
		k.b("hw_catwalk", e[0], e[1], e[4], {"loose": true, "y": y, "look": e[5], "size": [snappedf(e[2] / 3.0, 0.0001), 1.0, snappedf(e[3] / 2.2, 0.0001)]})
	B("hw_stair", -10.2, -8.0, 90)
	B("hw_stair", 10.2, -17.8, 270)
	# finished halos on their way across the hall, high over everything
	_rail(-6.0, 7.6, 11.0 + float(Room.UP[0]))
	# the levers: the press's and belt 1's where one sees what they do, belt 2's under the arcade
	B("power_lever_floor_modern", 3.6, -7.4, 0, {"power": PRESS})
	B("power_lever_floor_modern", -3.6, -7.4, 0, {"power": 1})
	_switch(2, -4.6, 2.835, 180)
	_sign(0, 0.0, 7.62, 2.6, 180)
	_sign(9, 0.0, 1.5, 2.845, 180)
	for e: Array in [[2, -12.845, 2.95, -17.0, 90], [3, 12.845, 2.95, -17.06, 270], [5, -7.0, 2.95, 2.845, 180], [5, 7.0, 2.95, 2.845, 180],
			[7, -12.845, 2.95, -1.6, 90], [4, 12.845, 2.95, -1.6, 270],   # (where belt 2 goes, over its openings)
			[10, 1.6, 0.8, -22.845, 0], [10, -3.47, 1.0, 2.845, 180]]:
		_sign(e[0], e[1], e[2], e[3], e[4])
	B("wd_rack", -9.7, -13.0, 90, {"look": 1})
	B("wd_rack", 9.55, -10.2, 270, {"look": 1})
	for x: float in [-3.4, 3.4]:
		S("furniture/table_medium_long", x, -4.22, 0)


func _foundry() -> void:
	B("hw_pot", -24.6, -20.6, 0, {"look": 0})
	B("hw_pot", -19.6, -20.8, 0, {"look": 1})
	B("hw_pot", -25.2, -14.2, 90, {"look": 0})
	for e: Array in [[-24.6, -20.6, 1.0], [-19.6, -20.8, 0.5], [-25.2, -14.2, 1.0]]:
		k.light(e[0], 2.7, e[1], GLOW, 7.5, 3.4 * float(e[2]))
	for e: Array in [[-20.0, -14.6, 20], [-22.0, -11.4, 80]]:
		S("tool_anvil", e[0], e[1], e[2])
	S("med_workbench", -17.0, -13.2, 0)
	_sign(7, -17.0, 2.95, -8.155, 180)


func _polishing() -> void:
	for e: Array in [[16.2, -22.2, 0, 0], [20.0, -22.2, 0, 1], [23.8, -22.2, 0, 0], [26.2, -18.6, 270, 0], [26.2, -12.6, 270, 1]]:
		B("hw_wheel", e[0], e[1], e[2], {"look": e[3]})
	for e: Array in [[19.9, -8.62], [21.5, -8.62]]:
		S("furniture/cabinet_medium", e[0], e[1], 180)
	_sign(4, 17.0, 2.95, -8.155, 180)
	S("furniture/table_medium_long", 16.8, -12.6, 90)
	S("furniture/table_medium_long", 23.2, -18.9, 0)


func _stores() -> void:
	# three racks with aisles between them, and the big crates before the hatch: whoever comes through it is in a tunnel first
	for e: Array in [[-26.2, 3.8], [-23.3, 3.6], [-20.4, 3.6]]:
		B("wd_rack", e[0], e[1], 90, {"look": 1})
	B("mu_crates", -24.5, -4.6)
	for e: Array in [[2, -17.0, 2.95, -7.845, 0], [8, -17.0, 2.95, 7.845, 180], [5, -13.155, 2.95, 5.5, 270], [10, -13.155, 1.0, 2.5, 270]]:
		_sign(e[0], e[1], e[2], e[3], e[4])


# The inspectors' tables: two rows, the aisle between them on the vent.
const TABLES := [[22.6, -5.3], [25.98, -5.3], [22.6, -2.1], [25.98, -2.1], [25.98, 1.1]]

func _quality() -> void:
	for e: Array in TABLES:
		S("med_workbench", e[0], e[1], 0)
	_switch(3, 24.5, 7.835, 180)   # (belt 3's lever, where one sees what it does)
	for e: Array in [[3, 17.0, 2.95, -7.845, 0], [6, 16.0, 2.95, 7.845, 180], [5, 13.155, 2.95, 5.5, 90], [10, 13.155, 1.0, 2.5, 90], [10, 25.7, 1.85, 7.845, 180]]:
		_sign(e[0], e[1], e[2], e[3], e[4])


func _lockers() -> void:
	k.starts(Vector2(-20.0, 15.0), Vector2(22.0, 17.4))
	_sign(8, -20.0, 2.95, 8.155, 0)
	_sign(1, -26.845, 2.0, 15.0, 90)
	# the lockers: a row along the north wall, one in the southwest corner, two islands back to back; a place left open here and there
	for e: Array in [[-26.2, 8.45, 0], [-25.38, 8.45, 0], [-24.56, 8.45, 0], [-22.9, 8.45, 0], [-22.08, 8.45, 0],
			[-26.55, 18.05, 90], [-26.55, 18.87, 90], [-26.55, 20.51, 90], [-26.55, 21.33, 90],
			[-23.3, 11.46, 180], [-22.48, 11.46, 180], [-21.66, 11.46, 180], [-20.0, 11.46, 180], [-23.3, 11.95, 0], [-21.66, 11.95, 0], [-20.84, 11.95, 0], [-20.0, 11.95, 0],
			[-22.0, 19.38, 180], [-21.18, 19.38, 180], [-19.54, 19.38, 180], [-22.0, 19.87, 0], [-20.36, 19.87, 0], [-19.54, 19.87, 0]]:
		S("halo_locker", e[0], e[1], e[2])
	for e: Array in [[7, -17.0, 2.95, 8.155, 0], [5, -13.155, 2.95, 15.0, 270]]:
		_sign(e[0], e[1], e[2], e[3], e[4])


# An overhead rail across the whole room at z, y high, on rods from the boards of the ceiling.
func _rail(z: float, y: float, boards: float) -> void:
	k.b("hw_rail", 0, z, 0, {"loose": true, "y": y, "size": [snappedf(25.6 / 6.0, 0.0001), 1.0, 1.0]})
	var from: float = y + Things.RAIL.y - 0.02
	for x: float in Things.rail_hangers(25.6):
		k.other({"type": "cylinder", "pos": [snappedf(x, 0.001), snappedf((from + boards) * 0.5, 0.001), z], "size": [0.05, snappedf(boards - from, 0.001), 0.05], "color": "#2e3238"})


func _packing() -> void:
	B("mu_doors", 0, 21.825, 180, {"look": 1})
	_rail(14.0, 4.3, 6.5 + float(Room.UP[1]))
	# two long racks across the room and two short ones beyond, the big crates in the way of who looks from the one side door to the other
	for e: Array in [[-8.2, 10.4], [-5.1, 10.4], [5.1, 10.4], [8.2, 10.4], [-7.6, 15.6], [7.6, 15.6]]:
		B("wd_rack", e[0], e[1], 0, {"look": 1})
	B("mu_crates", 0, 6.3)
	for x: float in [-3.3, 3.3]:
		S("furniture/table_medium_long", x, 14.0, 0)
	for e: Array in [[11, 0.0, 3.5, 21.785, 180], [7, -12.845, 2.95, 5.5, 90], [4, 12.845, 2.95, 5.5, 270], [8, -12.845, 2.95, 15.0, 90]]:
		_sign(e[0], e[1], e[2], e[3], e[4])


func _rejects() -> void:
	_sign(6, 12.845, 2.95, 18.0, 270)
	B("wd_rack", 15.95, 21.36, 180, {"look": 1})
	B("wd_rack", 24.3, 11.6, 90, {"look": 1})
	S("furniture/couch", 26.1, 17.4, 270)
	for e: Array in [[4, 16.0, 2.95, 8.155, 0], [5, 13.155, 2.95, 18.0, 90], [10, 25.7, 1.85, 8.155, 0]]:
		_sign(e[0], e[1], e[2], e[3], e[4])


# --- the clutter: what a factory has standing about on a busy morning
# Heights of what things stand on, over the floor. Nothing lies on a chair, a couch or a bench with a back: to the game those are whole boxes. Nor on a box
# of halos, a stack of them or an anvil, whose tops are not flat. Raw castings may lie on one another, on their stubs.
const TABLE := 0.754             # the furniture sets' tables and cabinets
const FORM := 0.379              # the plain bench (halloween/bench)
const WORKTOP := 0.844           # the carpenter's bench (med_workbench)
const LANE := 0.6                # a belt


# Goods on a belt, spread over its whole loop, not quite evenly; the first one `from` m along it. "crate*0.7": that much of its size.
func _ride(mid: Vector2, run: float, bend: float, yaw: float, goods: Array, from := 0.0) -> void:
	var belt: RefCounted = Belt.new()
	belt.run = run
	belt.bend = bend
	for i in goods.size():
		var s: float = from + belt.loop() * i / goods.size() + [0.0, 0.35, -0.3, 0.15, -0.1][i % 5]
		var at: Vector3 = belt.at(s, 0.0)
		var p := mid + Vector2(at.x, at.z).rotated(-deg_to_rad(yaw))
		P(goods[i].get_slice("*", 0), p.x, p.y, fposmod(yaw + rad_to_deg(belt.yaw(s)), 360.0), LANE + 0.005, {"scale": float(goods[i].get_slice("*", 1))} if "*" in goods[i] else {})


# A storage rack's load: rows from the bottom, [left bay, right bay]; a bay holds nothing, one thing or two ("this+that").
func _rack(x: float, z: float, yaw: float, rows: Array) -> void:
	var tops: Array = Racks.rack_tops(2.64)
	for i in rows.size():
		for bay in 2:
			var ids: PackedStringArray = str(rows[i][bay]).split("+", false)
			for j in ids.size():
				var id: String = ids[j].get_slice("*", 0)
				var at := Vector2(-0.74 + 1.48 * bay + (0.0 if ids.size() == 1 else -0.34 + 0.68 * j), 0.01 * ((i + j) % 3 - 1)).rotated(-deg_to_rad(yaw))
				P(id, x + at.x, z + at.y, fposmod(yaw + [0.0, 1.0, -1.0][(i + j + bay) % 3], 360.0), float(tops[i]) + 0.005, {"scale": float(ids[j].get_slice("*", 1))} if "*" in ids[j] else {})


# One on another.
func _pile(ids: Array, x: float, z: float, yaw: float, y := 0.0) -> void:
	for i in ids.size():
		var id: String = ids[i].get_slice("*", 0)
		if id in missing:
			return
		var large: float = float(ids[i].get_slice("*", 1)) if "*" in ids[i] else 1.0
		P(id, x, z, fposmod(yaw + [0.0, 7.0, -5.0, 11.0][i % 4], 360.0), snappedf(y, 0.001), {"scale": large} if large != 1.0 else {})
		y += k.size_of(id).y * large + 0.004


# A group: each [what, x, z, yaw] or [what, x, z, yaw, y] or [what, x, z, yaw, y, how large], y over `base`.
func _group(them: Array, base := 0.0) -> void:
	for e: Array in them:
		P(e[0], e[1], e[2], fposmod(e[3], 360.0), base + (float(e[4]) if e.size() > 4 else 0.0), {"scale": e[5]} if e.size() > 5 else {})


func _clutter() -> void:
	_c_hall()
	_c_catwalk()
	_c_foundry()
	_c_polishing()
	_c_stores()
	_c_quality()
	_c_lockers()
	_c_packing()
	_c_rejects()
	_c_belts()


func _c_hall() -> void:
	# in from the foundry, waiting for the press
	_pile(["halo_blank", "halo_blank"], -11.95, -22.2, 10)
	_pile(["halo_blank", "halo_blank"], -11.0, -22.3, 70)
	_pile(["halo_blank"], -11.5, -21.35, 140)
	_pile(["halo_blank", "halo_blank"], -9.25, -22.25, 30)
	_pile(["crate"], 7.6, -22.1, 4)
	_pile(["crate", "crate"], 0.35, -20.3, 4)
	_pile(["crate", "halo_box"], -0.55, -5.95, 6)
	_pile(["crate", "crate*0.7"], 7.4, -6.1, 3)
	_pile(["city/box_A", "halo_box"], 6.35, -6.0, 95)
	_pile(["halo_blank", "halo_blank", "halo_blank"], -9.4, -19.6, 15)
	_pile(["halo_blank", "halo_blank"], -10.3, -19.45, 80)
	_pile(["crate", "halo_box"], 8.2, -20.2, 5)
	_pile(["crate", "crate"], -12.25, -12.6, 91)
	_pile(["city/box_A"], -12.25, -11.5, 88)
	# the racks either side of the press: castings to the west of it, halos to the east
	_rack(-9.7, -13.0, 90, [["halo_blank", "halo_blank"], ["halo_blank", "crate*0.7"], ["crate*0.7", "halo_blank"], ["", "city/box_B"]])
	_rack(9.55, -10.2, 270, [["halo_stack+halo_stack", "halo_box"], ["halo_stack", "halo_stack+halo_stack"], ["halo_box+halo_box", ""], ["crate*0.7", ""]])
	_group([
		# the first look at what comes out: a bench under the window
		["med_workbench", -3.3, -22.2, 0], ["halo_stack", -3.7, -22.2, 0, WORKTOP], ["books", -2.9, -22.2, 12, WORKTOP], ["dungeon/stool", -3.2, -21.35, 0],
		# pressed and counted, in rows
		["halo_stack", 4.2, -22.3, 0], ["halo_stack", 4.95, -22.32, 40], ["halo_stack", 6.45, -22.3, 80], ["halo_stack", 4.25, -21.55, 10],
		["barrel", 12.2, -22.25, 0],
		# to go on belt 2 as soon as there is a place on it
		["halo_stack", 0.45, -5.95, 0],
		# oil for the press
		["barrel", -7.4, -6.15, 0], ["barrel", -6.43, -6.2, 60], ["dungeon/barrel_small", -6.9, -5.24, 0],
		# within reach of whoever climbs about in there
		["dungeon/barrel_small", -4.3, -11.3, 0], ["med_bucket", -3.45, -11.05, 20], ["tool_box", 4.2, -15.1, 32],
		# the fitters' corner under the catwalk
		["med_workbench", 12.3, -11.7, 270], ["tool_drill", 12.3, -11.95, 262, WORKTOP], ["tool_nails", 12.3, -11.2, 0, WORKTOP], ["tool_grindstone", 12.35, -10.1, 270], ["tool_sawhorse", 12.4, -8.9, 92],
		["barrel", 12.25, -7.6, 0], ["barrel", 12.25, -5.7, 30],
		["fire_extinguisher", -12.55, -14.4, 90],
		# under the arcade: where one sits down when the belt stands still
		["city/bench", 0.0, 2.35, 180], ["town_bin", 1.6, 2.35, 0], ["flower_pot_geraniums", -1.35, 2.45, 0, 0.0, 1.4],
		["crate", 3.6, 2.2, 92], ["barrel", -12.2, 2.2, 0], ["trash_can", 12.35, 2.35, 0], ["city/box_B", 11.45, 2.35, 5],
		# counted once more, on two tables right beside belt 2
		["halo_box", -3.9, -4.3, 0, TABLE], ["books", -3.0, -3.95, 18, TABLE], ["halo_stack", -2.7, -4.5, 0, TABLE], ["furniture/chair_stool", -1.85, -4.2, 0],
		["halo_stack", 2.7, -4.1, 0, TABLE], ["halo_stack", 3.4, -4.4, 40, TABLE], ["city/box_B", 4.12, -4.1, 8, TABLE], ["furniture/chair_stool", 1.85, -4.2, 0],
		["med_handcart", -6.0, -20.2, 4],
		# in nobody's way, says whoever put them there
		["city/box_A", 1.35, -20.3, 95], ["dungeon/barrel_small", 2.25, -20.35, 0],
	])


func _c_catwalk() -> void:
	_group([
		# the foreman's breakfast, with the best view in the house
		["furniture/table_small", 0.0, -22.35, 0], ["med_tankard", 0.0, -22.3, 20, TABLE], ["furniture/chair_C", -0.95, -22.35, 90],
		["flower_pot_geraniums", -5.6, -22.5, 0, 0.0, 1.3], ["flower_pot_geraniums", 5.6, -22.5, 80, 0.0, 1.3],
		# west: somebody is oiling the rail
		["tool_box", -12.45, -6.6, 92], ["med_bucket", -12.36, -7.5, 60],
		# east: what is always kept up here, nobody knows why
		["crate", 12.4, -8.4, 88, 0.0, 0.7], ["crate", 12.4, -7.55, 95, 0.0, 0.7], ["halo_stack", 12.4, -5.9, 0],
	], UP)


func _c_foundry() -> void:
	# raw castings, heaped by the door to the hall
	_pile(["halo_blank", "halo_blank", "halo_blank"], -13.75, -22.25, 0)
	_pile(["halo_blank", "halo_blank", "halo_blank"], -14.65, -22.3, 50)
	_pile(["halo_blank", "halo_blank"], -13.72, -21.35, 110)
	_pile(["halo_blank"], -14.6, -21.4, 20)
	_pile(["halo_blank"], -15.6, -22.25, 85)
	_pile(["halo_blank", "halo_blank", "halo_blank"], -19.4, -17.6, 25)
	_pile(["halo_blank", "halo_blank"], -18.45, -17.75, 100)
	# those that go to the stores
	_pile(["halo_blank", "halo_blank"], -13.75, -13.0, 35)
	_pile(["halo_blank"], -13.75, -12.1, 75)
	_pile(["crate", "halo_blank"], -26.2, -8.75, 2)
	_group([
		["crate", -13.85, -10.1, 88], ["barrel", -13.8, -8.9, 0], ["fire_extinguisher", -13.4, -19.5, 270],
		# sand for the molds, water for the tongs
		["med_sack", -26.42, -18.85, 92], ["med_sack", -26.42, -18.1, 85], ["barrel", -26.3, -17.05, 0], ["barrel", -26.3, -16.1, 45],
		["crate", -26.2, -9.8, 91],
		# the smiths' things: tongs on their rack, a bucket at each anvil
		["tool_tongs_rack", -22.4, -8.55, 180], ["tool_box_medieval", -21.05, -8.5, 178], ["trash_can", -19.5, -8.65, 0],
		["med_bucket", -19.05, -15.4, 30], ["med_bucket", -20.45, -10.95, 110], ["tool_hammer_smith", -20.5, -13.7, 12], ["tool_tongs", -21.2, -11.2, 80],
		["tool_bellows", -23.55, -13.5, 80],
		# one that is having its stubs sawn off, and what one drinks at that
		["halo_blank", -17.35, -13.2, 0, WORKTOP], ["med_tankard", -16.55, -13.2, 340, WORKTOP], ["dungeon/stool", -17.0, -12.35, 0],
		# the cart, half way to nowhere
		["med_handcart", -22.0, -17.3, 6],
	])


func _c_polishing() -> void:
	_group([
		# at every bench a stool; between them what one polishes with, and what has been
		["dungeon/stool", 16.2, -21.3, 0], ["dungeon/stool", 20.0, -21.3, 0], ["dungeon/stool", 23.7, -21.3, 0], ["dungeon/stool", 25.3, -18.6, 0], ["dungeon/stool", 25.2, -12.5, 0],
		["furniture/table_small", 18.1, -22.3, 0], ["halo_stack", 18.1, -22.3, 0, TABLE], ["furniture/table_small", 21.9, -22.3, 0], ["tool_chisel_roll", 21.9, -22.3, 0, TABLE],
		["furniture/cabinet_small", 26.35, -15.6, 270], ["beach_towels", 26.35, -15.6, 270, TABLE],
		["med_bucket", 14.4, -22.35, 0], ["med_bucket", 25.5, -22.35, 15], ["flower_pot_geraniums", 26.3, -21.5, 0, 0.0, 1.6],
		# used cloths go in the bin, or, now and then, in the basket
		["wheelie_bin", 13.7, -19.9, 90], ["beach_basket", 13.55, -20.9, 88],
		# shining, and lined up along the wall
		["halo_stack", 13.6, -13.7, 0], ["halo_stack", 13.6, -12.98, 30], ["halo_stack", 13.62, -11.55, 75], ["halo_stack", 13.6, -10.83, 10], ["halo_stack", 14.33, -13.35, 50],
		["halo_box", 13.6, -9.9, 90], ["halo_box", 13.6, -9.05, 86],
		# polish by the jar; somebody has polished something that isn't a halo, and is proud of it
		["halo_stack", 19.5, -8.62, 0, TABLE], ["party_disco_ball", 20.25, -8.62, 0, TABLE], ["restaurant/jar_A_medium", 21.05, -8.62, 0, TABLE], ["restaurant/jar_A_medium", 21.51, -8.6, 85, TABLE], ["restaurant/papertowel", 21.97, -8.62, 0, TABLE],
		["trash_can", 26.35, -9.95, 0], ["flower_pot_geraniums", 26.3, -8.75, 50, 0.0, 1.6],
		# two tables in the light, where the last speck comes off
		["halo_stack", 16.8, -13.3, 0, TABLE], ["halo_box", 16.75, -12.5, 90, TABLE], ["beach_towels", 16.85, -11.8, 80, TABLE], ["dungeon/stool", 15.65, -12.6, 0],
		["halo_stack", 22.5, -18.9, 0, TABLE], ["restaurant/jar_A_medium", 23.1, -18.7, 0, TABLE], ["halo_stack", 23.85, -18.95, 60, TABLE], ["dungeon/stool", 23.2, -17.75, 0],
		# a seat with a view of the shrine
		["city/bench", 20.6, -11.1, 180], ["flower_pot_geraniums", 22.0, -11.1, 0, 0.0, 1.3],
	])


func _c_stores() -> void:
	_rack(-26.2, 3.8, 90, [["halo_box+halo_box", "crate*0.7+crate*0.7"], ["halo_blank", "halo_box"], ["halo_stack", ""], ["crate*0.7", ""]])
	_rack(-23.3, 3.6, 90, [["halo_blank", "halo_blank"], ["halo_stack", "halo_stack+halo_stack"], ["crate*0.7", "halo_box"], ["", "crate*0.7"]])
	_rack(-20.4, 3.6, 90, [["dungeon/trunk_medium_A", "halo_box+halo_box"], ["halo_stack", "halo_blank"], ["", "halo_box+halo_box"], ["city/box_B", ""]])
	# set down between the doors, for now
	_pile(["crate", "crate"], -17.3, 2.25, 3)
	_pile(["crate", "halo_box"], -16.3, 2.3, 94)
	_pile(["city/box_A"], -17.2, 3.3, 8)
	# what the belt brought back, or is to take: nobody has the list
	_pile(["crate", "crate"], -24.7, -0.95, 356)
	_pile(["crate", "halo_blank"], -23.7, -0.95, 5)
	_pile(["city/box_A", "city/box_B"], -13.8, -7.3, 92)
	_pile(["city/box_A", "halo_box"], -13.8, -6.25, 88)
	_group([
		["dungeon/barrel_small", -16.25, 3.2, 0], ["barrel", -24.65, 0.05, 0], ["dungeon/barrel_small", -23.75, -0.02, 0],
		["halo_box", -14.75, -7.4, 4], ["city/box_B", -13.75, -5.3, 95],
		["dungeon/barrel_small", -18.98, -7.36, 0], ["dungeon/barrel_small", -19.84, -7.33, 86], ["dungeon/barrel_small", -20.72, -7.36, 183],
		["med_sack", -26.42, -7.42, 4], ["med_sack", -25.68, -7.4, 354],
		# the south wall: boxes, a trunk nobody has asked for in years
		["dungeon/trunk_medium_A", -26.35, 7.42, 180], ["city/box_B", -25.3, 7.4, 3], ["halo_box", -23.6, 7.55, 180], ["halo_box", -22.8, 7.55, 184], ["halo_box", -21.3, 7.55, 178],
		# the storekeeper's desk: sign for it
		["med_lectern", -19.15, 7.4, 180], ["lamp", -20.1, 7.4, 0],
		["barrel", -13.8, 7.32, 0], ["barrel", -14.78, 7.32, 50],
	])


func _c_quality() -> void:
	for e: Array in TABLES:   # a stool at each
		P("furniture/chair_stool", e[0] + 0.05, float(e[1]) + 0.76, 0)
	_group([
		# under the lamp: a raw one that has been sent on too soon; a stack that is being counted again; one that rattles
		["furniture/lamp_table", 22.1, -5.3, 0, WORKTOP, 0.7], ["halo_blank", 22.9, -5.3, 0, WORKTOP],
		["furniture/lamp_table", 25.48, -5.3, 0, WORKTOP, 0.7], ["halo_stack", 26.2, -5.3, 0, WORKTOP],
		["furniture/lamp_table", 22.1, -2.1, 0, WORKTOP, 0.7], ["band_tambourine", 22.68, -2.1, 0, WORKTOP], ["books", 23.14, -2.1, 92, WORKTOP],
		# lunch: also round, also with a hole in the middle
		["donut_tower", 25.55, -2.1, 0, WORKTOP], ["med_tankard", 26.35, -2.1, 340, WORKTOP],
		["furniture/lamp_table", 25.48, 1.1, 0, WORKTOP, 0.7], ["halo_blank", 26.28, 1.1, 0, WORKTOP],
		# the paperwork
		["furniture/cabinet_medium", 13.62, -6.95, 90], ["printer_hp", 13.62, -7.3, 90, TABLE], ["books", 13.62, -6.55, 85, TABLE],
		["bookcase_tall_modern", 19.05, -7.6, 0], ["bookcase_tall_modern", 20.12, -7.6, 0], ["bookcase_tall_modern", 22.26, -7.6, 0], ["flower_pot_geraniums", 13.6, -5.4, 0, 0.0, 1.4],
		# good enough; good enough; not sure
		["halo_stack", 13.62, 2.15, 0], ["halo_stack", 13.62, 2.87, 60],
		["halo_stack", 17.0, 2.5, 0], ["halo_stack", 17.72, 2.55, 45], ["halo_stack", 17.3, 3.25, 100],
		# by the window: a seat, for those who have looked at halos all morning
		["city/bench", 26.38, 5.0, 270], ["flower_pot_geraniums", 26.4, 3.6, 30, 0.0, 1.6], ["town_bin", 26.38, 6.5, 0],
	])
	_pile(["city/box_A", "halo_box"], 16.0, 2.65, 86)


func _c_lockers() -> void:
	_group([
		# benches, and what was dropped on them in a hurry
		["halloween/bench", -25.1, 9.75, 0], ["sport_racket_bag", -25.3, 9.75, 88, FORM], ["halloween/bench", -21.0, 18.25, 0], ["books", -20.5, 18.25, 14, FORM], ["med_tankard", -21.4, 18.25, 200, FORM],
		["halloween/bench", -21.4, 10.4, 0], ["beach_towels", -21.9, 10.4, 6, FORM], ["sport_basketball", -19.0, 11.7, 0],
		# under the count of days
		["city/bench", -26.38, 15.0, 90], ["flower_pot_geraniums", -26.4, 13.55, 0, 0.0, 1.6], ["flower_pot_geraniums", -26.4, 16.45, 90, 0.0, 1.6],
		# mugs, all of them somebody's; the flowers are from the packers
		["furniture/cabinet_medium", -13.62, 10.6, 270], ["furniture/cabinet_medium", -13.62, 12.2, 270], ["med_tankard", -13.62, 10.2, 262, TABLE], ["med_tankard", -13.62, 10.95, 280, TABLE], ["med_tankard", -13.62, 12.55, 270, TABLE],
		["flower_vase_roses", -13.62, 11.85, 0, TABLE], ["trash_can", -13.65, 9.3, 0],
		["city/bench", -13.62, 17.75, 270],
		# lost and found: mostly lost
		["yard_umbrella_yellow", -13.62, 21.35, 0], ["beach_basket", -14.5, 21.5, 183], ["sport_racket_bag", -15.3, 21.3, 8], ["sport_basketball", -16.0, 21.5, 0], ["city/box_B", -16.8, 21.4, 186],
	])


func _c_packing() -> void:
	_rack(-8.2, 10.4, 0, [["crate*0.7+crate*0.7", ""], ["halo_box", "halo_stack"], ["", ""], ["city/box_B", ""]])
	_rack(-5.1, 10.4, 0, [["", "crate*0.7"], ["halo_stack+halo_stack", ""], ["", "halo_box"]])
	_rack(5.1, 10.4, 0, [["halo_box", ""], ["", "halo_stack"], ["crate*0.7", "halo_box"]])
	_rack(8.2, 10.4, 0, [["", "crate*0.7"], ["halo_box+halo_box", ""], ["", ""], ["", "city/box_B"]])
	_rack(-7.6, 15.6, 0, [["crate*0.7", ""], ["halo_box", "halo_stack"], ["", "halo_box"]])
	_rack(7.6, 15.6, 0, [["halo_box+halo_box", ""], ["", "halo_stack"], ["crate*0.7", ""]])
	# to go out today: either side of the shipping doors
	_pile(["crate", "crate"], -2.95, 21.2, 3)
	_pile(["crate", "halo_box"], -4.0, 21.2, 92)
	_pile(["city/box_A", "city/box_A"], 2.95, 21.2, 88)
	_pile(["crate", "halo_box"], 4.0, 21.2, 4)
	_pile(["crate", "crate"], 12.2, 10.3, 91)
	_pile(["city/box_A", "city/box_B"], -12.2, 21.2, 87)
	# and tomorrow, in the middle of the floor
	_pile(["crate", "crate"], -0.55, 17.5, 4)
	_pile(["city/box_A"], 0.45, 17.45, 92)
	_pile(["crate", "crate"], -8.6, 18.7, 3)
	_pile(["crate", "halo_box"], -7.5, 18.75, 93)
	_pile(["city/box_A"], -8.1, 19.8, 6)
	_pile(["city/box_A", "city/box_B"], 8.3, 18.8, 88)
	_pile(["crate", "crate*0.7"], 9.35, 18.75, 2)
	# mis-shipped, and sent back: round, all of it, somebody at the other end meant well
	_pile(["pool_ring_donut", "pool_ring_candy"], -12.1, 12.35, 0)
	_group([
		["med_wheel", -12.4, 9.0, 90], ["weapon_shield_round", -12.2, 10.0, 0], ["beach_ring", -12.15, 11.15, 90],
		# the two packing tables
		["halo_box", -4.0, 13.8, 0, TABLE], ["tool_tape", -3.1, 13.75, 20, TABLE], ["halo_stack", -2.65, 14.25, 0, TABLE], ["furniture/chair_stool", -3.3, 12.85, 0],
		["halo_box", 2.65, 13.75, 0, TABLE], ["tool_tape", 3.3, 14.35, 340, TABLE], ["city/box_B", 3.95, 14.0, 4, TABLE], ["furniture/chair_stool", 3.4, 12.85, 0],
		["dungeon/barrel_small", -0.3, 18.45, 0], ["med_handcart", 3.6, 17.7, 86], ["halo_box", 8.7, 19.85, 178], ["halo_stack", -6.95, 19.75, 0],
		["trash_can", 9.3, 3.65, 0], ["halo_stack", -5.1, 3.6, 0], ["halo_stack", -4.38, 3.6, 40], ["halo_stack", -2.94, 3.62, 90], ["halo_box", 3.1, 3.5, 2], ["halo_box", 3.9, 3.5, 357],
		["barrel", 12.25, 7.8, 0], ["barrel", 12.25, 8.78, 40], ["wheelie_bin", 12.35, 13.2, 270], ["fire_extinguisher", 12.55, 14.6, 270],
		# returned with thanks
		["winter_present_box", 12.3, 21.35, 0], ["winter_present_box", 11.5, 21.35, 12], ["winter_present_round", 12.3, 20.5, 0],
	])


func _c_rejects() -> void:
	_rack(15.95, 21.36, 180, [["halo_blank", "halo_box"], ["pool_ducky_angel+pool_ducky_devil", "halo_stack"], ["flower_pot_geraniums", ""], ["plush_raccoon", "dungeon/trunk_medium_A"]])
	_rack(24.3, 11.6, 90, [["pumpkin", "halo_blank"], ["plush_raccoon", "pool_ducky_devil+pool_ducky_angel"], ["halo_box", "flower_pot_geraniums"], ["", "city/box_B"]])
	# the heap
	_pile(["halo_blank", "halo_blank", "halo_blank"], 15.95, 12.55, 0)
	_pile(["halo_blank", "halo_blank"], 16.85, 12.5, 60)
	_pile(["halo_blank"], 16.4, 13.4, 130)
	_pile(["halo_blank", "halo_blank"], 26.25, 21.2, 25)
	_pile(["halo_blank"], 25.35, 21.25, 95)
	_group([
		["trash_bag_pile", 16.2, 14.6, 12], ["sport_tricycle", 17.4, 13.35, 60], ["pumpkin", 17.5, 14.4, 0],
		# along the wall: a penguin, a pineapple, a pumpkin; how they got onto the line is being looked into
		["fruit_pineapple_big", 13.6, 8.8, 0], ["sarge_penguin", 13.55, 10.0, 90], ["pumpkin", 13.65, 11.1, 0], ["halo_stack", 13.6, 12.2, 0], ["sarge_penguin", 13.55, 13.1, 75],
		# and what else came down the belt: things with wheels, mostly
		["sport_bicycle", 26.42, 12.4, 91], ["band_tuba", 24.2, 8.6, 5], ["pumpkin", 26.25, 9.5, 0], ["med_wheel", 26.5, 10.6, 270], ["winter_sled", 26.4, 14.2, 2],
		# a couch that was one leg short, and has been the best seat in the building ever since
		["furniture/table_small", 26.3, 15.45, 270], ["med_tankard", 26.3, 15.5, 250, TABLE], ["furniture/lamp_standing", 26.3, 19.2, 0],
		# mending, for those who believe in second chances
		["med_workbench", 19.7, 21.35, 180], ["halo_blank", 19.35, 21.35, 0, WORKTOP], ["tool_nails", 20.15, 21.35, 0, WORKTOP], ["dungeon/stool", 19.7, 20.55, 0], ["med_bucket", 18.3, 21.4, 10],
		["crate", 21.55, 21.25, 4], ["plush_raccoon", 21.55, 21.25, 190, 0.904], ["city/box_A", 22.65, 21.25, 94], ["pool_ducky_angel", 22.65, 21.25, 160, 0.799], ["barrel", 24.0, 21.25, 0],
	])


func _c_belts() -> void:
	_ride(PRESS_AT, 6.0, 4.0, 0.0, ["halo_stack", "halo_blank", "halo_stack", "halo_box", "halo_blank", "halo_stack", "med_bucket", "halo_stack", "halo_box"], 1.0)
	_ride(Vector2(0, -1.6), 36.0, 1.0, 0.0, ["halo_box", "crate*0.7", "halo_stack", "halo_box", "dungeon/barrel_small", "halo_stack", "crate*0.7", "halo_box", "halo_blank"], 1.5)
	_ride(Vector2(21, 8), 5.4, 1.0, 90.0, ["pool_ducky_angel", "restaurant/jar_A_medium", "halo_stack*0.7", "pool_ducky_yellow"], 1.2)
