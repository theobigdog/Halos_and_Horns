# Choir Practice: heaven's own opera house on a ten-minute break, all indoors, 56 x 50 m. Writes the map file; "-- --ship" writes
# maps/choir_practice.json, "--rough" leaves the clutter out.
#   godot --headless --path . -s res://tools/new_maps/choir_practice.gd [-- --ship]
# North is -z. In the middle the house, under its painted dome, a horseshoe balcony round it; north of it, through the arch of the Great
# Organ, the stage with a wing either side and the fly loft over it; between them the orchestra pit. South the foyer (the angels' start).
# West: music library, three practice rooms, cloakroom. East: tea room, instrument store, box office. Behind the stage costumes, props and
# the scene dock (the demons' start).
# Floors: pit and trap room (under the stage) 0.02, everything from the house south 1.6, the stage and all behind it 2.4, balcony, organ
# lofts and fly bridge 5.6. Every room has two ways in or more.
# Hatches: BOTH teams, crouching: cloakroom to library, box office to tea room, the prompter's box (pit to stage). Demons only: two vents
# between the practice rooms, the star trap (stage to trap room), the gap in each of the organ's cases.
# Rooms are shells of choir_pieces.gd; every wall between two rooms has a side of its own in each, and a tall room's wall is two bands, one
# over the other. choir_practice_cut is the same map without its ceilings, for a look from above. Every place and number is a first guess.
# Not used by the game.
extends SceneTree

const PIT := 0.02                # tops of the floors
const HOUSE := 1.6
const STAGE := 2.4
const UP := 5.6
const TOP := 12.1                # the ceiling of the house and the fly loft
const BAND := 0.004              # a lower band ends this much under the upper one: a floor that runs through a doorway up there lies on it
const CANDLE := "#ffe2be"
const GOLDEN := "#ffd6a6"
const PALE := "#fff0dc"
const CURTAIN := 1               # links
const HOUSE_LIGHTS := 2
const ORGAN := 3

var k: RefCounted
var gaps := []                   # openings: {x: runs along x?, line, mid, wide (its piece), what, up: in the upper band?, y: its floor}
var Room: GDScript = load("res://scripts/choir_room.gd")
var Museum: GDScript = load("res://scripts/museum_room.gd")
var Store: GDScript = load("res://scripts/well_done_shapes.gd")


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Choir Practice", 28.7, 11, {"time": "dusk", "weather": "clear", "backdrop": "none", "mood": "intermission",
			"ceiling": 16, "ground_color": "#1c1712", "wall_color": "#241d17"})
	k.floors = _level
	_plan()
	_shell()
	_floors()
	_house()
	_stage()
	_trap()
	_foyer()
	_wings()
	_dock()
	_props_room()
	_costumes()
	_practice_rooms()
	_library()
	_instruments()
	_tea_room()
	_cloakroom()
	_box_office()
	_signs()
	_switches()
	k.starts(Vector2(0.0, 21.5), Vector2(20.0, -20.0))
	if not "--rough" in OS.get_cmdline_user_args():
		_clutter()
	k.shrine(-23.0, 7.0, HOUSE + 0.01)   # (the music library, the reader's rug: far from both starts)
	_apart()
	k.finished = true
	k.save("choir_practice")
	if not "--ship" in OS.get_cmdline_user_args():
		_cut()
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


# No two pieces may show a face in the same plane (tests/test_map_faces.gd): where two did, one of them steps back 2 to 20 mm.
func _apart() -> void:
	for p: Dictionary in k.pieces:
		var kind := str(p.get("kind", ""))
		var at: Array = p.get("pos", [0, 0, 0])
		var yaw := float((p.get("rot", [0, 0, 0]) as Array)[1])
		if p["type"] == "block" and p.get("color", "") == "#2a211a":   # (under the floors: their sides behind the boards' ends)
			p["size"] = [snappedf(p["size"][0] - 0.008, 0.001), p["size"][1], snappedf(p["size"][2] - 0.008, 0.001)]
		elif kind == "choir_ceiling":   # (its edges inside the walls, 7 mm past their backs; not where the foyer's two halves meet)
			var x0: float = at[0] - p["size"][0] * 1.5
			var x1: float = at[0] + p["size"][0] * 1.5
			x0 += 0.012 if absf(x0) > 0.01 else 0.0
			x1 -= 0.012 if absf(x1) > 0.01 else 0.0
			p["pos"] = [snappedf((x0 + x1) * 0.5, 0.001), at[1], at[2]]
			p["size"] = [snappedf((x1 - x0) / 3.0, 0.0001), p["size"][1], snappedf(p["size"][2] - 0.024 / 3.0, 0.0001)]
		elif kind in ["choir_stair"] and int(p.get("look", 0)) in [2, 3]:   # (its landing under the wings' boards)
			p["pos"] = [at[0], snappedf(at[1] - 0.004, 0.001), at[2]]
		elif kind == "choir_scene" and is_equal_approx(at[0], 27.3) and int(p.get("look", 0)) == 1:   # (two flats leaning side by side in the dock)
			p["pos"] = [snappedf(at[0] - 0.02, 0.001), at[1], at[2]]
		elif kind in ["choir_wall", "choir_opening", "choir_hatch", "choir_vent"]:
			if absf(yaw - 90.0) < 0.1 or absf(yaw - 270.0) < 0.1:   # (the tops where two walls meet in a corner)
				at = [at[0], snappedf(at[1] - 0.003, 0.001), at[2]]
				if absf(absf(at[0]) - 8.92) < 0.001 and at[1] < 0.1 and at[2] < -2.0:   # (beside the trap room's two doorways)
					at[2] = snappedf(at[2] + (0.003 if at[2] > -12.0 else -0.003), 0.001)
			elif kind == "choir_wall" and int(p.get("look", 0)) == 3 and p["size"][0] < 0.11:   # (the strips beside the quilted vents)
				at = [at[0], at[1], snappedf(at[2] - (0.003 if absf(yaw) < 0.1 else -0.003), 0.001)]
			p["pos"] = at


# How high the floor is (the stage's own, not the trap room's under it).
func _level(x: float, z: float) -> float:
	if z < -2.0:
		return STAGE
	return PIT if absf(x) < 9.0 and z < 3.0 else HOUSE


func _cut() -> void:
	var roofs := ["choir_ceiling", "choir_dome", "mu_ceiling", "wd_ceiling", "holy_chandelier"]
	var bands := ["choir_wall", "choir_opening"]
	k.pieces = k.pieces.filter(func(p: Dictionary) -> bool: return not (p.get("kind", "") in roofs or p.get("kind", "") in bands and p["pos"][1] > 5.5)).duplicate(true)
	for x: float in [-19.0, 0.0, 19.0]:
		for z: float in [-18.0, 0.0, 18.0]:
			k.light(x, 15.0, z, "#e8e2d8", 26.0, 3.0)
	k.said = []
	k.save("choir_practice_cut")


# --- the shell

# A piece with its foot at y, wherever the floor is.
func A(kind: String, x: float, y: float, z: float, yaw := 0.0, more := {}) -> void:
	var q := {"loose": true, "y": y - k.floor_at(x, z)}
	q.merge(more, true)
	k.b(kind, x, z, yaw, q)


# A piece on the floor: speaks for its place.
func B(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	var q := {"loose": true}
	q.merge(more, true)
	k.b(kind, x, z, yaw, q)
	if float(more.get("y", 0.0)) < 1.0 and kind != "choir_runner":
		var s: Vector3 = k.HB.size(kind) * (k.MapData.vec(more["size"]) if more.has("size") else Vector3.ONE)
		k.take(x, z, s.x, s.z, yaw, kind)


# Something to hide as; left out of the rough map.
func P(id: String, x: float, z: float, yaw := -1.0, y := 0.0, more := {}) -> void:
	if not "--rough" in OS.get_cmdline_user_args():
		k.prop(id, x, z, yaw, y, more)


# An opening in the line between two rooms, `clear` m wide, its floor at y. along x: the line runs along x at z = `line`.
func _gap(along_x: bool, line: float, mid: float, clear: float, y: float, what := "opening", up := false) -> void:
	gaps.append({"x": along_x, "line": line, "mid": mid, "wide": {"opening": clear + 1.2, "hatch": 2.4, "vent": 1.5}[what], "what": what, "up": up, "y": y})
	if not up:
		var deep := 3.2 if what == "opening" else 2.4
		k.take(mid if along_x else line, line if along_x else mid, clear + 0.3 if along_x else deep, deep if along_x else clear + 0.3, 0.0, "a doorway" if what == "opening" else "a " + what)


# One side of a room: from a to b along its line, facing `yaw`, from y0 up, h high (with what the ceiling hides), its openings cut.
func _side(along_x: bool, line: float, a: float, b: float, yaw: float, y0: float, h: float, look: int, up := false) -> void:
	var q := gaps.filter(func(g: Dictionary) -> bool: return g["x"] == along_x and g["up"] == up and absf(g["line"] - line) < 0.01 and g["mid"] > a and g["mid"] < b)
	q.sort_custom(func(l: Dictionary, r: Dictionary) -> bool: return l["mid"] < r["mid"])
	var at := a
	for g: Dictionary in q:
		var g0: float = g["mid"] - g["wide"] * 0.5
		if g0 < at - 0.01 or g0 + float(g["wide"]) > b + 0.01:
			k.said.append("an opening at %.1f on line %.1f does not fit between %.1f and %.1f" % [g["mid"], line, at, b])
		if g0 - at > 0.05:
			_wall("choir_wall", along_x, line, at, g0, yaw, y0, h, look)
		_wall("choir_" + str(g["what"]), along_x, line, g0, g0 + float(g["wide"]), yaw, maxf(g["y"], y0), h - maxf(float(g["y"]) - y0, 0.0), look)   # (higher than its room's floor: steps stand under it)
		at = g0 + float(g["wide"])
	if b - at > 0.05:
		_wall("choir_wall", along_x, line, at, b, yaw, y0, h, look)


func _wall(kind: String, along_x: bool, line: float, a: float, b: float, yaw: float, y0: float, h: float, look: int) -> void:
	if b - a > 27.0:   # (a piece is 30 m long at most)
		_wall(kind, along_x, line, a, (a + b) * 0.5, yaw, y0, h, look)
		_wall(kind, along_x, line, (a + b) * 0.5, b, yaw, y0, h, look)
		return
	var out: float = {0.0: 1.0, 180.0: -1.0, 90.0: 1.0, 270.0: -1.0}[yaw] * 0.08
	var mid := (a + b) * 0.5
	var unit := 1.5 if kind == "choir_vent" else 3.0
	A(kind, mid if along_x else line + out, y0, line + out if along_x else mid, yaw, {"look": look, "size": [snappedf((b - a) / unit, 0.0001), snappedf(h / 3.0, 0.0001), 1.0]})
	if kind == "choir_wall" and y0 < 3.0:
		k.take(mid if along_x else line, line if along_x else mid, b - a if along_x else 0.34, 0.34 if along_x else b - a, 0.0, "a wall")


# The four sides of a room, its floor at y0, h high; `hidden`: what its ceiling covers of its walls.
func _room(x0: float, z0: float, x1: float, z1: float, y0: float, h: float, look: int) -> void:
	var hh: float = h + float(Room.HIDDEN[look])
	_side(true, z0, x0, x1, 0.0, y0, hh, look)
	_side(true, z1, x0, x1, 180.0, y0, hh, look)
	_side(false, x0, z0, z1, 90.0, y0, hh, look)
	_side(false, x1, z0, z1, 270.0, y0, hh, look)


func _top(kind: String, look: int, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	A(kind, (x0 + x1) * 0.5, y, (z0 + z1) * 0.5, 0, {"look": look, "size": [snappedf((x1 - x0) / 3.0, 0.0001), 1.0, snappedf((z1 - z0) / 3.0, 0.0001)]})


# A spotlight at `from` on `to`: light where it is wanted, none on the ceiling and none through a wall into the next room.
func _beam(from: Vector3, to: Vector3, color: String, angle: float, reach: float, energy: float, more := {}) -> void:
	var d := (to - from).normalized()
	var p := {"type": "light", "pos": k._at(from.x, from.y, from.z), "rot": [snappedf(rad_to_deg(asin(d.y)), 0.1), snappedf(rad_to_deg(atan2(-d.x, -d.z)), 0.1) if absf(d.y) < 0.999 else 0.0, 0],
			"color": color, "range": reach, "energy": energy, "spot": true, "angle": angle, "always": true}
	p.merge(more, true)
	k.pieces.append(p)


func _glow(x: float, y: float, z: float, reach: float, energy: float, color := CANDLE, more := {}) -> void:
	k.light(x, y, z, color, reach, energy)
	k.pieces[-1].merge(more, true)


# What a room's ceiling lamps throw down (`at`: their places from its middle), and what floor and walls give back.
func _lamps(at: Array, x0: float, z0: float, x1: float, z1: float, y0: float, h: float, energy: float, back: float, color := CANDLE) -> void:
	var mid := Vector2(x0 + x1, z0 + z1) * 0.5
	for p: Vector2 in at:
		_beam(Vector3(mid.x + p.x, y0 + h - 0.2, mid.y + p.y), Vector3(mid.x + p.x, 0.0, mid.y + p.y), color, 58.0, h + 2.4, energy)
	# (one in the middle of each square or so of the room, so that none reaches far into the next)
	var w := x1 - x0
	var d := z1 - z0
	var nx := maxi(roundi(w / maxf(minf(w, d), 5.0)), 1)
	var nz := maxi(roundi(d / maxf(minf(w, d), 5.0)), 1)
	for i in nx:
		for j in nz:
			_glow(x0 + w * (i + 0.5) / nx, y0 + h * 0.6, z0 + d * (j + 0.5) / nz, minf(maxf(w / nx, d / nz) * 0.62 + 0.6, 7.0), back, color)


# Solid ground under a floor, up to y.
func _fill(x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	k.pieces.append({"type": "block", "pos": k._at((x0 + x1) * 0.5, y * 0.5, (z0 + z1) * 0.5), "size": [snappedf(x1 - x0, 0.001), snappedf(y, 0.001), snappedf(z1 - z0, 0.001)], "color": "#2a211a"})


# A stone floor, its top at y.
func _stone(kind: String, x0: float, z0: float, x1: float, z1: float, y: float, more := {}) -> void:
	var q := {"y": y - 0.1, "thick": 0.1}
	q.merge(more, true)
	k.g(kind, (x0 + x1) * 0.5, (z0 + z1) * 0.5, x1 - x0, z1 - z0, q)


# Boards: whole tiles scaled to fill it, their top at y.
func _boards(x0: float, z0: float, x1: float, z1: float, y: float, id: String, look := 1) -> void:
	var s := 1.5 if "small" in id else 3.0
	var nx := maxi(roundi((x1 - x0) / s), 1)
	var nz := maxi(roundi((z1 - z0) / s), 1)
	var kx := (x1 - x0) / (nx * s)
	var kz := (z1 - z0) / (nz * s)
	var p := {"type": "model", "model": id, "pos": [snappedf(x0 + s * kx * 0.5, 0.0001), snappedf(y - 0.113, 0.001), snappedf(z0 + s * kz * 0.5, 0.0001)],
		"repeat": nx if kx >= kz else nz, "repeat2": nz if kx >= kz else nx}   # (a tile repeats along its longer side first: models.gd row_step)
	if absf(kx - 1.0) > 0.001 or absf(kz - 1.0) > 0.001:
		p["size"] = [snappedf(kx, 0.0001), 1.0, snappedf(kz, 0.0001)]
	if look > 0:
		p["look"] = look
	k.pieces.append(p)


func _plan() -> void:
	# behind the stage
	_gap(false, -12.0, -19.5, 2.4, STAGE)              # costumes, props room
	_gap(false, 10.0, -19.5, 2.4, STAGE)               # props room, dock
	_gap(true, -14.0, -23.5, 1.8, STAGE)               # costumes, practice room A
	_gap(true, -14.0, -15.5, 2.4, STAGE)               # costumes, west wing
	_gap(true, -14.0, -5.5, 2.4, STAGE)                # props room, stage
	_gap(true, -14.0, 5.5, 2.4, STAGE)
	_gap(true, -14.0, 14.5, 3.0, STAGE)                # dock, east wing
	_gap(true, -14.0, 23.5, 2.4, STAGE)                # dock, instrument store
	# beside it
	_gap(false, -19.0, -12.0, 1.8, STAGE)              # west wing, practice rooms A, B, C
	_gap(false, -19.0, -8.0, 1.8, STAGE)
	_gap(false, -19.0, -4.0, 1.8, STAGE)
	_gap(true, -6.0, -24.0, 1.8, STAGE)                # B, C
	_gap(true, -10.0, -27.0, 0.55, STAGE, "vent")      # A, B: demons
	_gap(true, -6.0, -20.5, 0.55, STAGE, "vent")       # B, C: demons
	_gap(true, -2.0, -23.5, 2.4, STAGE)                # C, library (four steps down)
	_gap(false, 19.0, -8.0, 2.4, STAGE)                # east wing, instrument store
	_gap(true, -2.0, 23.5, 2.4, STAGE)                 # instrument store, tea room (four steps down)
	# the house
	for sg: float in [-1.0, 1.0]:
		_gap(false, sg * 18.0, 3.5, 2.4, HOUSE)        # library; tea room
		_gap(false, sg * 18.0, 11.5, 2.4, HOUSE)
		_gap(true, 16.0, sg * 12.5, 2.4, HOUSE)        # foyer
		_gap(false, sg * 16.0, 20.5, 2.4, HOUSE)       # foyer, cloakroom; box office
		_gap(true, 16.0, sg * 23.0, 1.1, HOUSE, "hatch")   # cloakroom, library; box office, tea room: both teams
		_gap(true, 16.0, sg * 8.95, 1.5, UP, "opening", true)   # balcony, the foyer's stairs
		_gap(true, -2.0, sg * 16.5, 1.8, UP, "opening", true)   # balcony, organ lofts
	_gap(true, 16.0, 0.0, 3.0, HOUSE)                  # foyer


func _shell() -> void:
	# the house: two bands; its north side is the organ
	var low := UP - HOUSE - BAND
	var high: float = TOP - UP + float(Room.HIDDEN[8])
	for e: Array in [[true, 16.0, -18.0, 18.0, 180.0], [false, -18.0, -2.0, 16.0, 90.0], [false, 18.0, -2.0, 16.0, 270.0], [true, -2.0, -18.0, -13.36, 0.0], [true, -2.0, 13.36, 18.0, 0.0]]:
		_side(e[0], e[1], e[2], e[3], e[4], HOUSE, low, 0)
		_side(e[0], e[1], e[2], e[3], e[4], UP, high, 8, true)
	A("choir_dome", 0, TOP, 7)
	# stage and wings
	high = TOP - UP + float(Room.HIDDEN[10])
	for e: Array in [[true, -14.0, -19.0, 19.0, 0.0], [false, -19.0, -14.0, -2.0, 90.0], [false, 19.0, -14.0, -2.0, 270.0], [true, -2.0, -19.0, -13.36, 180.0], [true, -2.0, 13.36, 19.0, 180.0]]:
		_side(e[0], e[1], e[2], e[3], e[4], STAGE, UP - STAGE - BAND, 2)
		_side(e[0], e[1], e[2], e[3], e[4], UP, high, 10, true)
	_top("mu_ceiling", 2, -19, -14, 0, -2, TOP)
	_top("mu_ceiling", 2, 0, -14, 19, -2, TOP)
	k.pieces.append({"type": "block", "pos": [0, TOP - 0.06, -2.65], "size": [26.8, 0.3, 0.6], "color": "#d9cdb0"})   # (over the organ: nobody looks from the house into the flies)
	k.pieces.append({"type": "block", "pos": [0, TOP + 0.03, -2.17], "size": [26.8, 0.22, 0.35], "color": "#d9cdb0"})   # (and from there to the ceiling's edge)
	# the foyer
	high = 7.6 - (UP - HOUSE) + float(Room.HIDDEN[9])
	for e: Array in [[true, 16.0, -16.0, 16.0, 0.0], [true, 25.0, -16.0, 16.0, 180.0], [false, -16.0, 16.0, 25.0, 90.0], [false, 16.0, 16.0, 25.0, 270.0]]:
		_side(e[0], e[1], e[2], e[3], e[4], HOUSE, low, 1)
		_side(e[0], e[1], e[2], e[3], e[4], UP, high, 9, true)
	_top("choir_ceiling", 0, -16, 16, 0, 25, HOUSE + 7.6)
	_top("choir_ceiling", 0, 0, 16, 16, 25, HOUSE + 7.6)
	# the rest: one band each, [x0, z0, x1, z1, floor, height, wall, ceiling, its look]
	for r: Array in [[-28, -25, -12, -14, STAGE, 4.5, 7, "wd_ceiling", 3], [-12, -25, 10, -14, STAGE, 4.5, 7, "wd_ceiling", 3], [10, -25, 28, -14, STAGE, 6.0, 2, "wd_ceiling", 3],
			[-28, -14, -19, -10, STAGE, 3.5, 3, "choir_ceiling", 1], [-28, -10, -19, -6, STAGE, 3.5, 3, "choir_ceiling", 1], [-28, -6, -19, -2, STAGE, 3.5, 3, "choir_ceiling", 1],
			[19, -14, 28, -2, STAGE, 4.0, 2, "wd_ceiling", 3], [-28, -2, -18, 16, HOUSE, 5.0, 4, "choir_ceiling", 1], [18, -2, 28, 16, HOUSE, 5.0, 5, "choir_ceiling", 0],
			[-28, 16, -16, 25, HOUSE, 4.0, 7, "wd_ceiling", 3], [16, 16, 28, 25, HOUSE, 4.0, 7, "wd_ceiling", 3]]:
		_room(r[0], r[1], r[2], r[3], r[4], r[5], r[6])
		_top(r[7], r[8], r[0], r[1], r[2], r[3], float(r[4]) + float(r[5]))
	# the trap room: its south side is the stage's own; the stairs go out at either side
	_wall("choir_wall", true, -14.0, -9.0, 9.0, 0.0, PIT, 2.18, 6)
	for sg: float in [-1.0, 1.0]:
		_wall("choir_wall", false, sg * 9.0, -14.0, -12.72, 90.0 if sg < 0.0 else 270.0, PIT, 2.18, 6)
		_wall("choir_wall", false, sg * 9.0, -11.28, -2.16, 90.0 if sg < 0.0 else 270.0, PIT, 2.18, 6)
	A("choir_stair", -23.5, HOUSE, -1.845, 0, {"look": 2})
	A("choir_stair", 23.5, HOUSE, -1.845, 0, {"look": 3})
	k.take(-23.5, -1.2, 3.6, 2.4, 0.0, "steps")
	k.take(23.5, -1.2, 3.6, 2.4, 0.0, "steps")


# Solid ground under everything but the pit and the trap room, and a floor on it.
func _floors() -> void:
	var a := STAGE - 0.11
	var b := HOUSE - 0.11
	_fill(-28.0, -25.0, 28.0, -14.0, a)
	_fill(-28.0, 16.0, 28.0, 25.0, b)
	_fill(-18.0, 3.0, 18.0, 16.0, b)
	for sg: float in [-1.0, 1.0]:
		var side := func(x0: float, x1: float, z0: float, z1: float, y: float) -> void: _fill(minf(x0 * sg, x1 * sg), z0, maxf(x0 * sg, x1 * sg), z1, y)
		side.call(13.4, 28.0, -14.0, -2.0, a)
		side.call(11.0, 13.4, -14.0, -3.2, a)
		side.call(9.0, 11.0, -14.0, -12.76, 2.19)      # (under the stage's own slab, either side of the stair from the trap room)
		side.call(9.0, 11.0, -11.24, -3.2, 2.19)
		side.call(9.0, 13.4, -3.2, -2.0, HOUSE - 0.01)   # (the organ stands on it, and brings its own floor)
		side.call(18.0, 28.0, -2.0, 16.0, b)
		side.call(9.0, 18.0, -2.0, 3.0, b)
	# the pit and the trap room
	_boards(-9, -2.08, 9, 3, PIT, "dungeon/floor_wood_small", 1)
	_stone("paving", -9, -14, 9, -2.08, PIT, {"wear": 5})
	# the house: boards, a green carpet down the middle and round behind the seats
	var wood := "dungeon/floor_wood_large"
	_boards(-18, -2, -9, 3, HOUSE, wood)
	_boards(9, -2, 18, 3, HOUSE, wood)
	_boards(-18, 3, 18, 16, HOUSE, wood)
	A("choir_runner", 0, HOUSE, 9.6, 90, {"size": [snappedf(12.4 / 3.0, 0.0001), 1.0, snappedf(1.9 / 1.8, 0.0001)]})
	# the foyer: cream marble in a green border
	for e: Array in [[-16, 16, 16, 17.2], [-16, 23.8, 16, 25], [-16, 17.2, -14.8, 23.8], [14.8, 17.2, 16, 23.8]]:
		_stone("marble", e[0], e[1], e[2], e[3], HOUSE, {"style": 3})
	_stone("marble", -14.8, 17.2, 14.8, 23.8, HOUSE, {"style": 1})
	_boards(-28, 16, -16, 25, HOUSE, "dungeon/floor_wood_small")
	_boards(16, 16, 28, 25, HOUSE, "dungeon/floor_wood_small")
	_boards(-28, -2, -18, 16, HOUSE, wood + "_dark")
	A("choir_runner", -23, HOUSE, 7, 90, {"size": [3.0, 1.0, 3.0]})
	_stone("marble", 18, -2, 28, 16, HOUSE, {"style": 5})
	# the wings, as dark as the stage; behind them
	for sg: float in [-1.0, 1.0]:
		_boards(minf(sg * 11.0, sg * 19.0), -14, maxf(sg * 11.0, sg * 19.0), -3.2, STAGE, wood + "_dark")
		_boards(minf(sg * 13.4, sg * 19.0), -3.2, maxf(sg * 13.4, sg * 19.0), -2, STAGE, "dungeon/floor_wood_small_dark")
	_boards(-28, -14, -19, -2, STAGE, "dungeon/floor_wood_small")
	_boards(19, -14, 28, -2, STAGE, "dungeon/floor_wood_small_dark")
	_boards(-28, -25, -12, -14, STAGE, "dungeon/floor_wood_small")
	_boards(-12, -25, 10, -14, STAGE, "dungeon/floor_wood_small_dark")
	_stone("cobbles", 10, -25, 28, -14, STAGE)


# --- the house

func _house() -> void:
	A("choir_organ", 0, HOUSE, -2.3)
	k.take(-11.2, -2.3, 4.4, 1.8, 0.0, "the organ")
	k.take(11.2, -2.3, 4.4, 1.8, 0.0, "the organ")
	A("choir_pit", 0, 0.0, 0.5)
	A("choir_balcony", 0, UP - 0.3, 7)
	for p: Vector2 in Room.balcony_columns():
		B("choir_column", p.x, p.y + 7.0)
	A("holy_chandelier", 0, TOP + 2.22 - 4.8, 7, 0, {"size": [4.0, 4.0, 4.0]})
	# seats: six rows in four blocks, an aisle down the middle and one down either side
	for i in 6:
		for sg: float in [-1.0, 1.0]:
			B("choir_seats", sg * 3.6, 5.5 + 1.3 * i, 180, {"size": [snappedf(5.0 / 3.0, 0.0001), 1.0, 1.0]})
			B("choir_seats", sg * 9.75, 5.5 + 1.3 * i, 180, {"size": [1.5, 1.0, 1.0]})
	# light: the chandelier, a lamp under the balcony in every other bay, a few candles in the boxes, and what the organ gets from the front
	var on := {"power": HOUSE_LIGHTS}
	_glow(0, 9.6, 7, 12.5, 3.2, CANDLE, on)
	_glow(0, 12.6, 7, 7.5, 1.6, PALE, on)
	_beam(Vector3(0, 10.4, 7), Vector3(0, 0, 7), CANDLE, 62.0, 13.5, 6.5, on)
	var n := 0
	for e: Array in Room.balcony_bays():
		n += 1
		_beam(Vector3(e[0], UP - 0.4, float(e[1]) + 7.0), Vector3(e[0], 0, float(e[1]) + 7.0), GOLDEN, 60.0, 5.6, 2.0, on)
	for sg: float in [-1.0, 1.0]:
		for z: float in [0.0, 6.0, 12.5]:
			_glow(sg * 16.2, 7.9, z, 5.0, 1.0, GOLDEN, on)
		_glow(sg * 6.0, 7.9, 14.4, 5.5, 0.8, GOLDEN, on)
		_beam(Vector3(sg * 13.5, 6.6, 7.0), Vector3(sg * 10.6, 5.4, -2.0), GOLDEN, 34.0, 13.0, 3.4)
		_beam(Vector3(sg * 5.0, 6.6, 12.4), Vector3(sg * 3.6, 9.6, -1.8), GOLDEN, 26.0, 18.0, 3.8)


# --- the stage, what is under it and over it

func _stage() -> void:
	A("choir_stage", 0, 0.0, -8)
	k.take(0, -8, 2.0, 2.0, 0.0, "the star trap")
	k.take(0, -2.9, 1.6, 2.4, 0.0, "the prompter's box")
	for sg: float in [-1.0, 1.0]:
		k.take(sg * 9.2, -12.0, 5.0, 2.2, 0.0, "a stairwell")
	A("choir_curtain", 0, STAGE, -3.9, 0, {"power": CURTAIN})
	A("choir_bridge", 0, UP - 0.2, -5.05)
	# what the bridge's rods and ropes hang from, and the side drapes: girders under the grid, cables
	for z: float in [-5.05 - 0.77, -5.05 + 0.675]:
		_steel(Vector3(0, TOP - 0.52, z), Vector3(22.0, 0.4, 0.3 if z < -5.0 else 0.14))
	# side drapes, and what is painted behind them: the sea at evening
	for sg: float in [-1.0, 1.0]:
		for z: float in [-7.0, -10.2]:
			B("choir_drape", sg * 9.9, z)
			for x: float in [-0.7, 0.7]:
				_steel(Vector3(sg * 9.9 + x, (STAGE + 5.98 + TOP - 0.3) * 0.5, z), Vector3(0.016, TOP - 0.3 - STAGE - 5.98, 0.016))
	# the stage's front goes on into the organ's towers
	for sg: float in [-1.0, 1.0]:
		k.pieces.append({"type": "block", "pos": [sg * 9.04, 1.985, -2.62], "size": [0.12, 0.79, 1.16], "color": "#3a2618"})
		k.pieces.append({"type": "block", "pos": [sg * 11.24, 2.18, -3.185], "size": [4.28, 0.4, 0.03], "color": "#5a3722"})   # (its edge behind the organ, seen through the demons' gap)
	# light: the brightest place in the house. From the flies down, from the balcony's front onto the singers, the footlights up
	for x: float in [-6.0, 0.0, 6.0]:
		_beam(Vector3(x, 11.6, -7.4), Vector3(x * 0.8, STAGE, -8.6), PALE, 48.0, 14.0, 34.0)
		_glow(x, 5.0, -8.6, 7.5, 4.5, CANDLE)
		_beam(Vector3(x, 10.9, -9.0), Vector3(x, 4.6, -13.8), CANDLE, 52.0, 12.0, 14.0)   # (the back wall: who stands before it stands out)
	for sg: float in [-1.0, 1.0]:
		_beam(Vector3(sg * 7.5, 7.4, 13.2), Vector3(sg * -2.5, STAGE + 0.8, -8.0), PALE, 22.0, 28.0, 9.0)
	_glow(0, 8.8, -8.4, 9.0, 1.8, "#c4d4dc")
	for x: float in [-7.0, -3.5, 3.5, 7.0]:
		_glow(x, 2.85, -2.45, 3.4, 1.5, GOLDEN)   # (the footlights: their flames give no light of their own)
	_glow(0, 3.15, -2.7, 2.4, 1.2, GOLDEN)   # (under the prompter's hood)


func _steel(at: Vector3, s: Vector3) -> void:
	k.pieces.append({"type": "block", "pos": [snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001)], "size": [s.x, snappedf(s.y, 0.001), s.z], "color": "#1d1b1a"})


func _trap() -> void:
	A("choir_stair", 0, PIT, -8, 0, {"look": 4})   # (up to the star: a demon walks up it and jumps)
	for x: float in [-4.6, 4.6]:
		for z: float in [-11.2, -5.4]:
			_glow(x, 1.75, z, 5.6, 2.2, CANDLE)
	# the orchestra's place, lit by its own stands
	A("choir_keys", -7.0, PIT, 0.5, 90, {"power": ORGAN})
	k.take(-7.0, 0.5, 1.6, 2.8, 0.0, "the console")
	for x: float in [-5.0, 0.0, 5.0]:
		_glow(x, 1.7, 0.6, 4.6, 1.3, GOLDEN)


func _wings() -> void:
	for sg: float in [-1.0, 1.0]:
		A("choir_loft", sg * 15.0, STAGE, -6.3, 0, {"look": 0 if sg < 0.0 else 1})
		k.take(sg * 13.1, -8.3, 1.8, 5.2, 0.0, "a stair")
		_beam(Vector3(sg * 15.6, 8.4, -10.6), Vector3(sg * 15.6, 0, -10.6), CANDLE, 58.0, 9.4, 7.0)
		_glow(sg * 15.0, 5.2, -10.4, 7.0, 2.7, CANDLE)
		_glow(sg * 15.6, 4.5, -4.2, 5.0, 2.1, CANDLE)
		_glow(sg * 15.0, 8.2, -4.4, 6.0, 1.9, CANDLE)
		_glow(sg * 12.5, 9.6, -10.6, 7.5, 1.4, CANDLE)


# --- the foyer

func _foyer() -> void:
	A("choir_doors", 0, HOUSE, 24.83, 180)
	k.take(0, 24.4, 4.0, 1.4, 0.0, "the front doors")
	for sg: float in [-1.0, 1.0]:
		B("choir_stair", sg * 5.95, 17.055, 0, {"look": 0 if sg < 0.0 else 1})
		A("gilt_balustrade", sg * 9.63, UP, 17.02, 90, {"size": [0.55, 1.0, 1.0]})   # (the landing's end)
		_lamps(Room.ceiling_lamps(16.0, 9.0), minf(0.0, sg * 16.0), 16.0, maxf(0.0, sg * 16.0), 25.0, HOUSE, 7.6, 2.2, 1.0)
		_glow(sg * 5.6, 3.6, 21.6, 6.0, 0.7, GOLDEN)
		_glow(sg * 12.9, 3.6, 19.4, 4.5, 0.8, GOLDEN)


# --- the other rooms: their ceilings' lamps, and what belongs in the rough map

func _dock() -> void:
	_lamps(Store.ceiling_lamps(18.0, 11.0, 3), 10, -25, 28, -14, STAGE, 6.0, 2.8, 2.6, PALE)


func _props_room() -> void:
	_lamps(Store.ceiling_lamps(22.0, 11.0, 3), -12, -25, 10, -14, STAGE, 4.5, 3.0, 2.6)


func _costumes() -> void:
	_lamps(Store.ceiling_lamps(16.0, 11.0, 3), -28, -25, -12, -14, STAGE, 4.5, 2.4, 2.0)


func _practice_rooms() -> void:
	for i in 3:
		_lamps(Room.ceiling_lamps(9.0, 4.0), -28, -14 + 4 * i, -19, -10 + 4 * i, STAGE, 3.5, 1.6, 0.8)


func _library() -> void:
	_lamps(Room.ceiling_lamps(10.0, 18.0), -28, -2, -18, 16, HOUSE, 5.0, 3.4, 2.7, CANDLE)


func _instruments() -> void:
	_lamps(Store.ceiling_lamps(9.0, 12.0, 3), 19, -14, 28, -2, STAGE, 4.0, 2.8, 2.3)


func _tea_room() -> void:
	_lamps(Room.ceiling_lamps(10.0, 18.0), 18, -2, 28, 16, HOUSE, 5.0, 1.6, 0.7, PALE)


func _cloakroom() -> void:
	_lamps(Store.ceiling_lamps(12.0, 9.0, 3), -28, 16, -16, 25, HOUSE, 4.0, 2.0, 1.5)


func _box_office() -> void:
	_lamps(Store.ceiling_lamps(12.0, 9.0, 3), 16, 16, 28, 25, HOUSE, 4.0, 2.0, 1.5)


# Over the doorways, what is behind them: [x, z (on the wall's face), yaw, sign, floor, how high over it, how far out (before a pipe)].
func _signs() -> void:
	A("choir_sign", 0, UP + 0.45, 16.22, 0, {"look": 0})
	for e: Array in [[-18.845, -12.0, 90, 8, STAGE, 2.74, 0.1], [-18.845, -8.0, 90, 9, STAGE, 2.74, 0.1], [-18.845, -4.0, 90, 10, STAGE, 2.67, 0.1], [18.845, -8.0, 270, 7, STAGE, 2.74, 0.1],
			[-15.5, -13.845, 0, 5, STAGE, 2.74, 0.1], [-5.5, -13.845, 0, 4, STAGE, 2.74, 0.1], [5.5, -13.845, 0, 4, STAGE, 2.74, 0.1], [14.5, -13.845, 0, 6, STAGE, 2.74, 0.1], [14.5, -14.155, 180, 16, STAGE, 2.74, 0.1],
			[-17.845, 3.5, 90, 11, HOUSE, 3.24, 0.0], [-17.845, 11.5, 90, 11, HOUSE, 3.24, 0.0], [17.845, 3.5, 270, 12, HOUSE, 3.24, 0.0], [17.845, 11.5, 270, 12, HOUSE, 3.24, 0.0],
			[-15.845, 20.5, 90, 13, HOUSE, 3.24, 0.0], [15.845, 20.5, 270, 14, HOUSE, 3.24, 0.0], [-12.5, 16.155, 0, 17, HOUSE, 3.22, 0.0], [12.5, 16.155, 0, 17, HOUSE, 3.22, 0.0],
			[-3.6, 16.155, 0, 15, HOUSE, 2.75, 0.06], [3.6, 16.155, 0, 15, HOUSE, 2.75, 0.06]]:
		var out := Vector2(0, float(e[6])).rotated(-deg_to_rad(e[2]))
		A("choir_sign", float(e[0]) + out.x, float(e[4]) + float(e[5]), float(e[1]) + out.y, e[2], {"look": e[3]})


# What the levers and the button switch: links 1 to 3.
func _switches() -> void:
	A("power_lever_wall_modern", 3.0 - 0.6, HOUSE + 1.1, 16.24, 0, {"power": HOUSE_LIGHTS, "look": 3})
	k.take(2.4, 16.3, 0.5, 0.5, 0.0, "a switch")
	A("power_lever_wall_modern", -18.76, STAGE + 1.1, -6.0, 90, {"power": CURTAIN, "look": 1})
	k.take(-18.7, -6.0, 0.5, 0.5, 0.0, "a switch")
	A("power_button_medieval", -7.0 + 0.09, PIT + 0.9, 0.5 - 1.12, 90, {"power": ORGAN, "look": 3})   # (in the gilt frame on the console's front)


# --- the clutter: props to hide as and small furniture, room by room, in a file of its own; --rough leaves all of it out

func _clutter() -> void:
	load("res://tools/new_maps/choir_practice_clutter.gd").new(self).all()
