# Halo Works: the factory where halos are made, all indoors, 54 x 45 m, on a sunny morning. Writes the map file; "-- --ship" writes
# maps/halo_works.json, "--rough" leaves the clutter out.
#   godot --headless --path . -s res://tools/new_maps/halo_works.gd [-- --ship]
# North is -z. In the middle the press hall, 26 x 26 m and 11 m high, with the Great Press, belt 1 round it and a catwalk all round at
# 4 m. West of it foundry and stores, east polishing and quality control; south packing between the lockers (the angels' start) and the
# rejects (the demons'). Every room has two ways in or more.
# Belts: 1 round the press; 2 from the stores through the hall to quality control (its openings fit both teams, crouching); 3 from
# quality control to the rejects (demons only). Other hatches: foundry to stores for both teams; vents from polishing to quality control and
# from the lockers to packing, and the crawl under the press, for demons only.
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

var k: RefCounted
var wires := 10
var gaps := []                   # openings: [along x?, the line, its middle on it, how wide the piece is, what]
var windows := {}                # which outer sides have windows: "x0 z0 side" -> true
var Room: GDScript = load("res://scripts/halo_works_room.gd")
var Things: GDScript = load("res://scripts/halo_works_things.gd")
var Belt: GDScript = load("res://scripts/conveyor_belt.gd")


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Halo Works", 27.7, 7, {"time": "day", "weather": "clear", "backdrop": "island", "sky": "gold_morning", "mood": "morning_shift",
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
	k.finished = true
	k.save("halo_works")
	if not "--ship" in OS.get_cmdline_user_args():
		_cut()
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


func _cut() -> void:
	k.pieces = k.pieces.filter(func(p: Dictionary) -> bool:
		return not p.get("kind", "") in ["hw_ceiling", "hw_catwalk", "hw_stair", "hw_rail", "hw_sign"] and not (str(p.get("kind", "")).begins_with("hw_") and float(p["pos"][1]) > 3.0)).duplicate(true)
	for p: Dictionary in k.pieces:   # (walls down to a man's height and a half; a wall with windows as a plain one)
		if p.get("kind", "") == "hw_window":
			p["kind"] = "hw_wall"
		if p.get("kind", "") in ["hw_wall", "hw_door", "hw_hatch", "hw_vent", "hw_belt", "hw_belt_low"]:
			p["size"][1] = minf(p["size"][1], 0.97)
	k.said = []
	k.save("halo_works_cut")


# --- the shell

# An opening in the line between two rooms: `clear` m wide. along x: the line runs along x at z = `line`.
func _gap(along_x: bool, line: float, mid: float, what := "door", clear := 2.4) -> void:
	gaps.append([along_x, line, mid, {"door": clear + 1.2, "hatch": 2.4, "vent": 1.5, "belt": 6.0, "belt_low": 6.0}[what], what])
	if "belt" in what:   # (the belt itself speaks for its floor)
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


# A room: four sides and its ceiling at h. sides: what each of the four is made of (north, south, west, east).
func _shell(x0: float, z0: float, x1: float, z1: float, h: float, room: int, sides: Array, color := WARM, lamps := [8.0, 1.2, 0.6]) -> void:
	var hh: float = h + float(Room.UP[1]) + 0.1
	_side(true, z0, x0, x1, 0.0, hh, room, sides[0])
	_side(true, z1, x0, x1, 180.0, hh, room, sides[1])
	_side(false, x0, z0, z1, 90.0, hh, room, sides[2])
	_side(false, x1, z0, z1, 270.0, hh, room, sides[3])
	_top(x0, z0, x1, z1, h, 1, color, lamps)


func _top(x0: float, z0: float, x1: float, z1: float, h: float, look: int, color: String, lamps: Array, start := "") -> void:
	var mid := Vector2(x0 + x1, z0 + z1) * 0.5
	k.b("hw_ceiling", mid.x, mid.y, 0, {"loose": true, "look": look, "y": h, "size": [snappedf((x1 - x0) / 3.0, 0.0001), 1.0, snappedf((z1 - z0) / 3.0, 0.0001)]})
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
	k.b("hw_sign", x, z, yaw, {"loose": true, "look": look, "y": y})


func P(id: String, x: float, z: float, yaw := -1.0, y := 0.0, more := {}) -> void:
	if not "--rough" in OS.get_cmdline_user_args():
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
	_gap(false, -13.0, -1.6, "belt")          # belt 2, both teams
	_gap(false, 13.0, -1.6, "belt")
	_gap(true, 8.0, 21.0, "belt_low")         # belt 3, demons and small goods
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
	_side(false, -13.0, 3.0, 22.0, 90.0, 6.9, PACKING)
	_side(false, 13.0, 3.0, 22.0, 270.0, 6.9, PACKING)
	_top(-13, 3, 13, 22, 6.5, 1, WARM, [9.0, 1.1, 0.5], "off")
	_shell(-27, -23, -13, -8, 6.4, FOUNDRY, ["wall", "wall", "window", "wall"], "#ffc38a", [8.5, 1.2, 0.45])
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
	k.g("concrete", 0, -10, 26, 26, {"y": F - 0.1, "thick": 0.1})
	k.g("concrete", 0, 12.5, 26, 19, {"y": F - 0.1, "thick": 0.1})
	k.g("pavers", -20, -15.5, 14, 15, {"y": F - 0.1, "thick": 0.1})
	k.g("marble", 20, -15.5, 14, 15, {"y": F - 0.1, "thick": 0.1, "style": 1})
	k.g("concrete", -20, 0, 14, 16, {"y": F - 0.1, "thick": 0.1})
	k.g("marble", 20, 0, 14, 16, {"y": F - 0.1, "thick": 0.1, "style": 1})
	k.g("marble", -20, 15, 14, 14, {"y": F - 0.1, "thick": 0.1, "style": 2})
	k.g("concrete", 20, 15, 14, 14, {"y": F - 0.1, "thick": 0.1})


# --- the rooms

func _hall() -> void:
	B("hw_press", PRESS_AT.x, PRESS_AT.y, 0, {"power": PRESS})
	_belt(PRESS_AT, 6.0, 4.0, 0.0, 1)
	_belt(Vector2(0, -1.6), 36.0, 1.0, 0.0, 2)
	_belt(Vector2(21, 8), 5.4, 1.0, 90.0, 3)
	# the catwalk: north and south between the corners, then the sides, open where a stair or a bridge arrives
	var y := UP - 0.3
	for e: Array in [[0.0, -21.85, 21.6, 2.1, 0, 1], [0.0, 1.85, 21.6, 2.1, 180, 1], [-11.85, -21.85, 2.1, 2.1, 0, 2], [11.85, -21.85, 2.1, 2.1, 0, 2], [-11.85, 1.85, 2.1, 2.1, 0, 2], [11.85, 1.85, 2.1, 2.1, 0, 2],
			[-11.85, -4.65, 10.9, 2.1, 90, 1], [-11.85, -10.85, 1.5, 2.1, 90, 2], [-11.85, -12.05, 0.9, 2.1, 90, 1], [-11.85, -13.2, 1.4, 2.1, 90, 2], [-11.85, -17.35, 6.9, 2.1, 90, 1],
			[11.85, -18.25, 5.1, 2.1, 270, 1], [11.85, -14.1, 3.2, 2.1, 270, 2], [11.85, -5.85, 13.3, 2.1, 270, 1],
			[-7.1, -13.2, 7.4, 1.4, 0, 0], [7.1, -13.2, 7.4, 1.4, 0, 0]]:
		k.b("hw_catwalk", e[0], e[1], e[4], {"loose": true, "y": y, "look": e[5], "size": [snappedf(e[2] / 3.0, 0.0001), 1.0, snappedf(e[3] / 2.2, 0.0001)]})
	B("hw_stair", -10.2, -8.0, 90)
	B("hw_stair", 10.2, -17.8, 270)
	# finished halos on their way across the hall, high over everything
	k.b("hw_rail", 0, -6.0, 0, {"loose": true, "y": 7.6, "size": [snappedf(25.6 / 6.0, 0.0001), 1.0, 1.0]})
	# the levers: the press's and belt 1's where one sees what they do, belt 2's under the arcade
	B("power_lever_floor_modern", 3.6, -7.4, 0, {"power": PRESS})
	B("power_lever_floor_modern", -3.6, -7.4, 0, {"power": 1})
	_switch(2, -4.6, 2.835, 180)
	_sign(0, 0.0, 7.62, 2.6, 180)
	_sign(9, 0.0, 1.5, 2.845, 180)
	for e: Array in [[2, -12.845, 2.95, -17.0, 90], [3, 12.845, 2.95, -17.0, 270], [5, -7.0, 2.95, 2.845, 180], [5, 7.0, 2.95, 2.845, 180]]:
		_sign(e[0], e[1], e[2], e[3], e[4])


func _foundry() -> void:
	B("hw_pot", -24.6, -20.6, 0, {"look": 0})
	B("hw_pot", -19.6, -20.8, 0, {"look": 1})
	B("hw_pot", -25.2, -14.2, 90, {"look": 0})
	for e: Array in [[-24.6, -20.6, 1.0], [-19.6, -20.8, 0.5], [-25.2, -14.2, 1.0]]:
		k.light(e[0], 2.7, e[1], GLOW, 6.0, 2.2 * float(e[2]))
	for e: Array in [[-20.0, -14.6, 20], [-22.0, -11.4, 80]]:
		S("tool_anvil", e[0], e[1], e[2])


func _polishing() -> void:
	for e: Array in [[16.2, -22.2, 0, 0], [20.0, -22.2, 0, 1], [23.8, -22.2, 0, 0], [26.2, -18.6, 270, 0], [26.2, -12.6, 270, 1]]:
		B("hw_wheel", e[0], e[1], e[2], {"look": e[3]})


func _stores() -> void:
	for e: Array in [[-25.0, 3.4, 0], [-20.6, 3.4, 0]]:
		B("wd_rack", e[0], e[1], e[2], {"look": 1})


func _quality() -> void:
	for z: float in [-5.4, 3.0]:
		S("med_workbench", 24.6, z, 90)


func _lockers() -> void:
	k.starts(Vector2(-20.0, 15.0), Vector2(22.0, 17.4))
	_sign(8, -20.0, 2.75, 8.155, 0)
	_sign(1, -26.845, 2.0, 15.0, 90)


func _packing() -> void:
	B("mu_doors", 0, 21.83, 180, {"look": 1})
	k.b("hw_rail", 0, 14.0, 0, {"loose": true, "y": 4.3, "size": [snappedf(25.6 / 6.0, 0.0001), 1.0, 1.0]})
	for e: Array in [[-6.0, 9.0, 0], [6.0, 9.0, 0], [-6.0, 17.0, 0], [6.0, 17.0, 0]]:
		B("wd_rack", e[0], e[1], e[2], {"look": 1})


func _rejects() -> void:
	_sign(6, 12.845, 2.95, 18.0, 270)


# --- the clutter

func _clutter() -> void:
	pass
