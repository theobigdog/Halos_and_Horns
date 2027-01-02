# Well Done: the best restaurant in hell and its kitchen at dinner time, all indoors, 49 m across. Writes the map file; "-- --ship" writes
# maps/well_done.json.
#   godot --headless --path . -s res://tools/new_maps/well_done.gd [-- --ship]
# North is -z: the back of the house (a bakehouse, five ovens in a row you run through, the kitchen round its great range; a pantry west
# of it, a cold store and the dish pit east), then the pass, then the front of the house: dining room, bar, a lounge with a stage, the
# foyer, a cloakroom, a stair hall up to a balcony over the wine store. Every room has two ways in or more. Only demons fit: the ash pit
# beside the ovens, the hatches pantry to staff room and cold store to dish pit, and the dumbwaiter from the kitchen up to the balcony.
# Rooms are shells of well_done_pieces.gd (_shell); every wall between two rooms has a side of its own in each. Heights: floor 0.02, loft
# over the ovens and balcony 3.02. well_done_cut is the same map without its ceilings and upper walls, for a look from above.
# A little train goes round the kitchen on the shelf up there, for the look of it (well_done_train.gd).
# Every place and number is a first guess. Not used by the game.
extends SceneTree

const F := 0.02                  # top of every floor
const UP := 3.0                  # the loft and the balcony, over the floor
const KITCHEN := 0
const DINING := 1
const COLD := 2
const STORE := 3
const WARM := "#ffd2a4"          # copper lamps
const EMBER := "#ff7a35"         # ovens, range
const ICE := "#a9d4ff"
const AMBER := "#ffb070"         # the front of the house

var k: RefCounted
var ceilings := 0
var coffers := []                # the front rooms' ceilings: [its floor (Rect2), how high its sheet is]
var gaps := []                   # openings: [along x?, the line, its middle on it, how wide the piece is, hatch?]
var Shapes: GDScript = load("res://scripts/well_done_shapes.gd")


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Well Done", 24.6, 11, {"time": "night", "weather": "clear", "backdrop": "none", "mood": "well_done",
			"ceiling": 8, "ground_color": "#241d1c", "wall_color": "#2c2321"})
	k.floors = func(_x: float, _z: float) -> float: return F
	_plan()
	_ovens()
	_range()
	_kitchen()
	_bakehouse()
	_loft()
	_train()
	_pantry()
	_staff()
	_freezer()
	_dishes()
	_pass()
	_dining()
	_balcony()
	_wine()
	_stairs()
	_foyer()
	_cloaks()
	_bar()
	_lounge()
	k.shrine(0.0, 4.8, 0.03)   # (in the middle of the dining room, before the pass, between the candle stands)
	k.finished = true
	k.save("well_done")
	if "--ship" in OS.get_cmdline_user_args():
		load("res://scripts/bg_tasks.gd").finish_all()
		quit()
		return
	var all: Array = k.pieces
	k.pieces = all.filter(func(p: Dictionary) -> bool: return p.get("kind", "") != "wd_ceiling" and not p.has("over")).duplicate(true)
	for p: Dictionary in k.pieces:   # (walls down to a man's height and a half)
		if p.get("kind", "") in ["wd_wall", "wd_opening"] and float(p["pos"][1]) < 1.0:
			p["size"][1] = minf(p["size"][1], 0.97)
	k.pieces = k.pieces.filter(func(p: Dictionary) -> bool: return not (p.get("kind", "") in ["wd_wall", "wd_opening", "hell_chandelier", "disco_ball"] and float(p["pos"][1]) > 2.0))
	for x in [-16.0, 0.0, 16.0]:
		for z in [-16.0, 0.0, 16.0]:
			k.light(x, 11.0, z, "#e6dccf", 26.0, 5.0)
	k.said = []
	k.save("well_done_cut")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


# --- the shell

# An opening in the line between two rooms: `clear` m wide. along x: the line runs along x at z = `line`.
func _gap(along_x: bool, line: float, mid: float, clear: float, hatch := false) -> void:
	gaps.append([along_x, line, mid, (1.5 if clear < 1.0 else 3.0) if hatch else clear + 1.2, hatch])
	if not hatch:
		k.take(mid if along_x else line, line if along_x else mid, clear + 0.3 if along_x else 3.4, 3.4 if along_x else clear + 0.3, 0.0, "a doorway")
	else:
		k.take(mid if along_x else line, line if along_x else mid, 1.3 if along_x else 2.6, 2.6 if along_x else 1.3, 0.0, "a hatch")


# One side of a room: from a to b along its line, facing `yaw`, h high from y, its openings cut.
func _side(along_x: bool, line: float, a: float, b: float, yaw: float, h: float, look: int, y := F, cut := true) -> void:
	var q := []
	if cut:
		for g: Array in gaps:
			if g[0] == along_x and absf(float(g[1]) - line) < 0.01 and float(g[2]) > a and float(g[2]) < b:
				q.append([g[2], g[3], g[4]])
	q.sort_custom(func(l: Array, r: Array) -> bool: return l[0] < r[0])
	var at := a
	for g: Array in q:
		var g0: float = float(g[0]) - float(g[1]) * 0.5
		if g0 < at - 0.01 or g0 + float(g[1]) > b + 0.01:
			k.said.append("an opening at %.1f on line %.1f does not fit between %.1f and %.1f" % [g[0], line, at, b])
		if g0 - at > 0.05:
			_wall("wd_wall", along_x, line, (at + g0) * 0.5, g0 - at, yaw, h, look, y)
		_wall("wd_opening", along_x, line, g[0], g[1], yaw, h, (Shapes.WALK_IN_BACK if g[0] < -20.0 else Shapes.WALK_IN) if look == KITCHEN and not along_x and line == 12.0 and g[0] < -9.0 else look + (4 if g[2] else 0), y)   # (the cold store's doors open into the kitchen; by the stairs one is folded back, or no angel gets past it)
		at = g0 + float(g[1])
	if b - at > 0.05:
		_wall("wd_wall", along_x, line, (at + b) * 0.5, b - at, yaw, h, look, y)


func _wall(kind: String, along_x: bool, line: float, mid: float, long: float, yaw: float, h: float, look: int, y: float) -> void:
	var out: float = {0.0: 1.0, 180.0: -1.0, 90.0: 1.0, 270.0: -1.0}[yaw] * 0.08
	k.b(kind, mid if along_x else line + out, line + out if along_x else mid, yaw, {"loose": true, "look": look, "y": y - F, "size": [snappedf(long / 3.0, 0.0001), snappedf(h / 3.0, 0.0001), 1.0]})
	if kind == "wd_wall" and y < 1.0:
		k.take(mid if along_x else line, line if along_x else mid, long if along_x else 0.34, 0.34 if along_x else long, 0.0, "a wall")


# A room: four sides (those not in `skip`: "n", "e", "s", "w"), its ceiling at h.
func _shell(x0: float, z0: float, x1: float, z1: float, h: float, look: int, skip := "", top := true) -> void:
	var hh: float = h + Shapes.ceiling_up(look)
	if not "n" in skip:
		_side(true, z0, x0, x1, 0.0, hh, look)
	if not "s" in skip:
		_side(true, z1, x0, x1, 180.0, hh, look)
	if not "w" in skip:
		_side(false, x0, z0, z1, 90.0, hh, look)
	if not "e" in skip:
		_side(false, x1, z0, z1, 270.0, hh, look)
	if top:
		_ceiling(x0, z0, x1, z1, h, look)


func _ceiling(x0: float, z0: float, x1: float, z1: float, h: float, look: int, lamps := [8.0, 1.7]) -> void:
	ceilings += 1 if look == DINING else 0   # (two rooms' beams share a wall: each room's a hair wider and higher than the last one's)
	var hair := ceilings * 0.008 if look == DINING else 0.0
	if look == DINING:
		coffers.append([Rect2(x0, z0, x1 - x0, z1 - z0), h + hair * 0.5 + Shapes.ceiling_up(look)])
	k.b("wd_ceiling", (x0 + x1) * 0.5, (z0 + z1) * 0.5, 0, {"loose": true, "look": look, "y": h + hair * 0.5, "size": [snappedf((x1 - x0 + hair) / 3.0, 0.0001), 1.0, snappedf((z1 - z0 + hair) / 3.0, 0.0001)]})
	for p: Vector2 in Shapes.ceiling_lamps(x1 - x0, z1 - z0, look):
		k.light((x0 + x1) * 0.5 + p.x, F + h - float(Shapes.LAMP_DROP[look]) - 0.12, (z0 + z1) * 0.5 + p.y, [WARM, AMBER, ICE, WARM][look], lamps[0], lamps[1])


# Something that hangs, at the gilt boss of the coffer nearest to (x, z), or where two beams cross: nothing else up there holds it (Ted, Dec 31:
# they hung in the air, 4 to 30 cm short). tall: from its origin to its top. Answers where its origin came to be.
func _hang(kind: String, x: float, z: float, scale: float, tall: float, beam := false, more := {}) -> Vector3:
	for c: Array in coffers:
		var r: Rect2 = c[0]
		if r.has_point(Vector2(x, z)):
			var bay := Vector2(r.size.x / roundi(r.size.x / 3.0), r.size.y / roundi(r.size.y / 3.0))
			var at := (Vector2(x, z) - r.position) / bay
			at = r.position + (at.round() if beam else at.floor() + Vector2(0.5, 0.5)) * bay
			var d := {"y": snappedf(float(c[1]) - (0.255 if beam else 0.02) - tall * scale, 0.001), "size": [scale, scale, scale]}   # (the boss goes into its plate, its plate a hair into the beams)
			d.merge(more, true)
			B(kind, at.x, at.y, 0, d)
			return Vector3(at.x, d["y"], at.y)
	assert(false, "no ceiling over %s, %s" % [x, z])
	return Vector3.ZERO


func _tiles(x0: float, z0: float, x1: float, z1: float, id: String, top: float, more := {}) -> void:
	var s := 1.5 if "small" in id else 3.0
	var nx := roundi((x1 - x0) / s)
	var nz := roundi((z1 - z0) / s)
	var flip: bool = more.get("flip", false)
	var tall := 0.38 if "kitchen" in id else 0.113
	var p := {"type": "model", "model": id, "pos": [x0 + s * 0.5, snappedf(top + (tall if flip else -tall), 0.001), (z0 + s * 0.5) if not flip else (z0 + s * (nz - 0.5))]}
	if flip:
		p["rot"] = [180, 0, 0]
	if nx > 1:
		p["repeat"] = nx
	if nz > 1:
		p["repeat2"] = nz
	for key in more:
		if key != "flip":
			p[key] = more[key]
	k.pieces.append(p)


func _block(x: float, y: float, z: float, w: float, h: float, d: float, color: String, more := {}) -> void:
	var p := {"type": "block", "pos": k._at(x, y, z), "size": [w, h, d], "color": color}
	p.merge(more)
	k.pieces.append(p)


func P(id: String, x: float, z: float, yaw := -1.0, y := 0.0, more := {}) -> void:
	k.prop(id, x, z, yaw, y, more)


# How high the next crate sits on a full one (of its own height: less than the box round it, which counts what sticks out).
const STACK := {"restaurant/bowl": 0.1, "restaurant/bowl_dirty": 0.11, "restaurant/plate": 0.062, "restaurant/plate_dirty": 0.062, "restaurant/plate_small": 0.062, "restaurant/crate_steak": 0.662, "restaurant/crate_potatoes": 0.722, "restaurant/crate_onions": 0.67, "restaurant/crate_tomatoes": 0.64, "restaurant/crate": 0.6, "restaurant/crate_ham": 0.6}


# One on top of another, each a little turned.
func pile(ids: Array, x: float, z: float, yaw: float, y := 0.0, more := {}) -> void:
	for i in ids.size():
		k.prop(ids[i], x, z, fposmod(yaw + [0.0, 7.0, -5.0, 11.0, -9.0, 4.0][i % 6] * (0.0 if ids[i].begins_with("restaurant/crate") else 1.0), 360.0), snappedf(y, 0.001), more)
		y += float(STACK.get(ids[i], k.size_of(ids[i]).y)) * float(more.get("scale", 1.0)) + 0.004


func D(id: String, x: float, z: float, yaw := 0.0, more := {}) -> void:   # scenery from the model sets
	var q := {"loose": true}
	q.merge(more, true)
	k.m(id, x, z, yaw, q)
	if float(more.get("y", 0.0)) < 1.5:
		var s: Array = k.Models.entry(id).get("size", [1, 1, 1])
		k.take(x, z, s[0], s[2], yaw, id)


func B(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	var q := {"loose": true}
	q.merge(more, true)
	k.b(kind, x, z, yaw, q)
	if float(more.get("y", 0.0)) < 1.0 and not kind in ["uc_runner"]:
		var s: Vector3 = k.HB.size(kind) * (k.MapData.vec(more["size"]) if more.has("size") else Vector3.ONE)
		k.take(x, z, s.x, s.z, yaw, kind)


func _plan() -> void:
	# doors and arches
	_gap(false, -12.0, -21.0, 2.4)            # bakehouse, pantry
	_gap(false, 12.0, -22.2, 1.8)             # bakehouse, cold store
	_gap(false, -12.0, -12.0, 2.4)            # kitchen, pantry
	_gap(false, 12.0, -12.0, 1.8)             # kitchen, cold store
	_gap(false, -12.0, -4.5, 1.8)             # kitchen, staff room
	_gap(false, 12.0, -4.5, 2.4)              # kitchen, dish pit
	_gap(true, 0.0, -11.25, 0.5, true)        # the dumbwaiter
	_gap(true, 0.0, -9.0, 1.8)                # the waiters' two doors, the pass between them
	_gap(true, 0.0, 9.0, 1.8)
	_gap(true, 0.0, 0.0, 6.0)
	_gap(true, -9.0, -21.0, 1.2, true)        # pantry, staff room: demons
	_gap(true, -9.0, 21.5, 1.2, true)         # cold store, dish pit: demons
	_gap(true, 0.0, -15.0, 1.8)               # staff room, wine
	_gap(true, 0.0, 15.0, 1.8)                # dish pit, bar
	_gap(true, 12.0, -13.5, 1.8)              # wine, stair hall
	_gap(false, -12.0, 13.5, 1.8)             # dining room, stair hall
	_gap(false, 12.0, 4.0, 3.0)               # dining room, bar
	_gap(false, 12.0, 11.0, 3.0)
	_gap(true, 15.0, 0.0, 4.8)                # dining room, foyer
	_gap(true, 15.0, 9.75, 1.8)               # dining room, lounge
	_gap(true, 15.0, 18.0, 3.6)               # bar, lounge
	_gap(false, -7.5, 19.5, 1.8)              # foyer, cloakroom
	_gap(false, 7.5, 19.5, 2.4)               # foyer, lounge
	_gap(false, -12.0, 21.0, 1.8)             # cloakroom, stair hall
	# rooms
	_shell(-12, -24, 12, 0, 5.4, KITCHEN, "", false)
	_ceiling(-12, -24, 12, -18, 5.4, KITCHEN)
	_ceiling(-12, -18, 12, -15, 5.4, KITCHEN)
	_ceiling(-12, -15, 12, 0, 5.4, KITCHEN, [8.5, 2.0])
	_shell(-24, -24, -12, -9, 4.4, STORE)
	_shell(-24, -9, -12, 0, 3.1, STORE)
	_shell(12, -24, 24, -9, 3.6, COLD)
	_shell(12, -9, 24, 0, 3.6, KITCHEN)
	_shell(-12, 0, 12, 15, 6.3, DINING, "w")
	_shell(12, 0, 24, 15, 3.9, DINING)
	_shell(-7.5, 15, 7.5, 24, 4.2, DINING)
	_shell(-12, 15, -7.5, 24, 3.1, DINING)
	_shell(7.5, 15, 24, 24, 4.5, DINING)
	_shell(-24, 12, -12, 24, 6.3, DINING, "n")
	# the wine store under the balcony, and the balcony, open to the dining room and the stair hall
	_side(true, 0.0, -24, -12, 0.0, 2.8, STORE)
	_side(true, 12.0, -24, -12, 180.0, 2.8, STORE)
	_side(false, -24.0, 0, 12, 90.0, 2.8, STORE)
	_side(false, -12.0, 0, 12, 270.0, 2.8, STORE)
	_side(false, -12.0, 0, 12, 90.0, 2.94, DINING, F, false)
	_side(false, -12.0, 12, 15, 90.0, 6.56, DINING)
	_side(true, 12.0, -24, -12, 0.0, 2.94, DINING)
	_side(true, 0.0, -24, -12, 0.0, 3.54, DINING, F + UP, false)
	_side(false, -24.0, 0, 12, 90.0, 3.54, DINING, F + UP, false)
	_ceiling(-24, 0, -12, 12, 6.3, DINING)
	for e: Array in [[0.0, 3.0, -24.0, -22.5, "small"], [0.0, 3.0, -19.5, -12.0, "small"], [3.0, 12.0, -24.0, -12.0, "large"]]:
		_tiles(e[2], e[0], e[3], e[1], "dungeon/floor_wood_%s" % e[4], F + UP, {"look": 1})
		_tiles(e[2], e[0], e[3], e[1], "dungeon/floor_wood_%s" % e[4], F + UP - 0.226, {"flip": true})
	for x: float in [-21.9, -18.0, -14.1]:
		_block(x, F + 2.67, 7.6, 0.24, 0.22, 8.6, "#3a2418")
	_block(-12.0, F + UP - 0.15, 6.75, 0.37, 0.34, 10.5, "#47261a")          # the balcony's edge, the beams over it, the post at its corner
	_block(-18.0, F + UP - 0.153, 12.0, 12.02, 0.34, 0.37, "#47261a")
	_block(-12.0, F + 6.384, 6.0, 0.44, 0.5, 12.0, "#47261a", {"over": true})
	_block(-18.0, F + 6.38, 12.0, 12.0, 0.5, 0.44, "#47261a", {"over": true})
	_block(-12.0, F + 3.2, 12.0, 0.5, 6.4, 0.5, "#47261a")
	_block(-12.0, F + 3.2, 12.0, 0.56, 0.24, 0.56, "#b98a3a")
	for e: Array in [[-22.5, 1.5, 0.12, 3.0], [-21.0, 3.0, 3.12, 0.12]]:     # the edge of the hole for the back stair
		_block(e[0], F + UP - 0.17, e[1], e[2], 0.33, e[3], "#47261a")
	# the floors
	_tiles(-12, -24, 12, 0, "restaurant/floor_kitchen", F)
	_tiles(12, -9, 24, 0, "restaurant/floor_kitchen", F)
	_tiles(-24, -24, -12, -9, "dungeon/floor_wood_large", F)
	_tiles(-24, -9, -12, 0, "dungeon/floor_wood_large", F)
	_tiles(-24, 0, -12, 12, "dungeon/floor_wood_large", F)
	k.g("marble", 18, -16.5, 12, 15, {"y": F - 0.1, "thick": 0.1, "style": 0})
	_tiles(-12, 0, 12, 15, "dungeon/floor_wood_large", F, {"look": 1})
	_tiles(12, 0, 24, 15, "dungeon/floor_wood_large", F, {"look": 1})
	_tiles(7.5, 15, 24, 24, "dungeon/floor_wood_small", F, {"look": 1})
	_tiles(-12, 15, -7.5, 24, "dungeon/floor_wood_small", F, {"look": 1})
	k.g("marble", 0, 19.5, 15, 9, {"y": F - 0.1, "thick": 0.1, "style": 5})
	k.g("marble", -18, 18, 12, 12, {"y": F - 0.1, "thick": 0.1, "style": 5})


# --- the back of the house

# Five ovens in a row, a thick wall each end of it; in the west one the ash pit runs through, too low for an angel.
func _ovens() -> void:
	for i in 5:
		B("wd_oven", -6.0 + 3.0 * i, -16.5, 0, {"look": [0, 1, 0, 2, 1][i]})
	for i in [0, 2, 4]:
		k.light(-6.0 + 3.0 * i, F + 1.2, -16.5, EMBER, 6.0, 2.2)
	for side: Array in [[-15.0, 0.0, 1.0], [-18.0, 180.0, -1.0]]:
		for x: float in [-9.75, 9.75]:
			k.b("wd_opening" if x < 0.0 else "wd_wall", x, side[0] - side[2] * 0.08, side[1], {"loose": true, "look": 4 if x < 0.0 else 0, "size": [1.5, 0.963, 1.0]})
	for e: Array in [[-11.17, 1.45, 1.62, 2.88], [-8.33, 1.45, 1.62, 2.88], [-9.75, 1.87, 1.22, 2.04], [9.75, 1.45, 4.46, 2.88]]:   # what is solid in them
		_block(e[0], F + e[1], -16.5, e[2], e[3], 2.66, "#3a201a")
	k.g("hell_cinders", -9.75, -16.5, 1.2, 2.9, {"y": F - 0.02, "thick": 0.05})
	for x: float in [-9.75, 9.75]:
		_tiles(x - 2.25, -18, x + 2.25, -15, "dungeon/floor_wood_small_dark", F + UP)
	k.light(-9.75, F + 0.5, -16.5, EMBER, 2.2, 0.8)
	D("dungeon/ladder_iron", -8.0, -14.8, 0)
	D("dungeon/stairs_wood", 8.9, -20.24, 180)


func _range() -> void:
	B("wd_range", 0, -7.5)
	for x: float in [-2.6, 2.6]:
		k.light(x, F + 2.0, -7.5, EMBER, 6.5, 2.4)
	var on := 0.925
	P("restaurant/pot_large", -3.85, -8.02, 0, on)
	P("restaurant/pot_A_stew", -2.75, -6.98, 0, on)
	P("restaurant/pot_B", -2.6, -8.03, 90, on)
	P("restaurant/pan_A", -0.55, -8.0, 180, on)
	P("restaurant/pot_large", 0.55, -6.98, 0, on)
	P("restaurant/pan_B", -1.6, -6.95, 0, on)
	P("restaurant/pot_A", 1.65, -8.0, 90, on)
	P("restaurant/pot_B_stew", 2.65, -6.98, 90, on)
	P("restaurant/pan_006", 3.85, -8.05, 180, on)
	P("restaurant/pot_large", 3.85, -6.95, 0, on)
	for e: Array in [[-3.85, -8.02], [0.55, -6.98], [2.65, -6.98]]:
		k.fx("steam", e[0], F + 1.45, e[1], {"scale": 0.7})
	# the gas wheel: every burner leaps up
	B("power_wheel_medieval", -5.0, -0.17, 180, {"y": 1.25, "power": 1, "size": [1.1, 1.1, 1.1]})
	for b: Array in [[-3.3, -7.5], [-1.1, -7.5], [1.1, -7.5], [3.3, -7.5]]:
		k.fx("fire", b[0], F + 0.95, b[1], {"scale": 1.1, "power": 1, "power_start": "off"})
	k.pieces.append({"type": "light", "pos": [0, 1.9, -7.5], "color": "#ff8a2a", "range": 11.0, "energy": 3.4, "always": true, "power": 1, "power_start": "off", "flicker": 7.0})


func _kitchen() -> void:
	# two long steel tables between the ovens and the range: vegetables on one, meat on the other
	for x: float in [-5.05, -2.8, 2.8, 5.05]:
		P("restaurant/kitchentable_A_large", x, -11.7, 0)
	var t := 0.755
	P("restaurant/cuttingboard", -5.5, -11.33, 0, t)
	P("restaurant/bowl", -4.4, -12.0, 0, t)
	P("restaurant/food_ingredient_tomato", -2.8, -11.2, 70, t)
	P("restaurant/cuttingboard", -2.6, -12.0, 175, t)
	P("restaurant/food_ingredient_onion_rings", -2.6, -12.0, 10, t + 0.075)
	P("restaurant/food_ingredient_lettuce", -5.7, -12.16, 180, t)
	P("restaurant/cuttingboard", 2.5, -11.3, 0, t)
	P("restaurant/food_ingredient_steak", 2.4, -11.3, 20, t + 0.075)
	P("restaurant/pan_006", 2.2, -12.1, 100, t)
	P("restaurant/food_ingredient_ham", 5.2, -12.0, 10, t)
	P("restaurant/cuttingboard", 5.2, -11.2, 184, t)
	P("restaurant/food_ingredient_steak", 5.2, -11.2, 0, t + 0.075)
	P("restaurant/food_ingredient_cheese", 4.1, -11.25, 180, t)
	# crates under and beside them
	pile(["restaurant/crate", "restaurant/crate_potatoes"], -7.3, -13.12, 86, 0.0, {"scale": 0.7})
	pile(["restaurant/crate", "restaurant/crate_steak"], 7.4, -11.9, 90, 0.0, {"scale": 0.7})
	P("med_bucket", 1.1, -12.9, 40)
	P("med_bucket", -1.2, -10.5, 200)
	# the west wall: sink and counters, cupboards over them
	for i in 3:
		D(["restaurant/kitchencounter_straight_A_backsplash", "restaurant/kitchencounter_sink_backsplash", "restaurant/kitchencounter_straight_B_backsplash"][i], -11.05, -9.6 + 1.5 * i, 90, {"color": "#c9b8ac"})
	for i in 2:
		D("restaurant/kitchencabinet_half", -11.42, -9.6 + 3.0 * i, 90, {"y": 1.75, "color": "#c9b8ac"})
	D("restaurant/shelf_papertowel_decorated", -11.62, -8.1, 90, {"y": 1.6})
	P("restaurant/pot_B", -10.95, -10.0, 0, 0.755)
	D("restaurant/jar_C_large", -11.35, -9.25, 90, {"y": 0.755})
	D("restaurant/jar_D_large", -11.35, -6.2, 90, {"y": 0.755})
	pile(["restaurant/crate", "restaurant/crate", "restaurant/crate_lettuce"], -11.2, -14.2, 92, 0.0, {"scale": 0.75})
	# the east wall: stoves under a hood, the fridge in the corner
	for z: float in [-9.4, -7.85]:
		P("restaurant/stove_multi", 10.92, z, 270)
		D("restaurant/extractorhood", 11.25, z, 270, {"y": 2.0})
	P("restaurant/pan_A", 10.75, -9.35, 270, 0.93)
	P("restaurant/pot_A", 10.7, -7.7, 200, 0.93)
	k.fx("steam", 10.7, F + 1.3, -7.7, {"scale": 0.6})
	P("restaurant/fridge_A", 11.4, -1.25, 270)
	P("restaurant/oven", 10.95, -14.2, 270)   # (clear of the cold store's open door)
	P("restaurant/pot_large", 11.0, -14.2, 260, 1.515)
	P("trash_can", 9.9, -6.4, 0)
	P("fire_extinguisher", 11.65, -10.55, 270)
	# by the pass: plates stacked and waiting, a table to put them up on
	for x: float in [-8.55, -6.3, 6.3, 8.55]:
		P("restaurant/kitchentable_A_large", x, -2.95, 0)
	P("restaurant/food_burger", -9.3, -3.32, 0, t)
	P("restaurant/food_burger", -9.3, -2.57, 90, t)
	P("restaurant/food_dinner", -8.55, -3.0, 180, t)
	P("dungeon/plate_stack", 8.1, -2.75, 0, t)
	P("restaurant/pan_B", 9.05, -3.0, 0, t)
	for e: Array in [[-7.79, -2.62], [-7.02, -2.95], [-5.6, -2.8], [5.57, -2.9], [6.4, -2.8]]:
		P("dungeon/plate_stack", e[0], e[1], 0, t)
	B("wd_sign", -4.75, -0.16, 180, {"look": 3, "y": 1.85, "size": [1.1, 1.1, 1.0]})
	B("hook_rail", 5.1, -0.17, 180, {"y": 1.95, "size": [1.7, 1.7, 1.7]})
	D("restaurant/shelf_papertowel_decorated", 7.0, -0.3, 180, {"y": 1.6})
	for x: float in [-9.75, 9.75]:
		B("hook_rail", x, -14.8, 0, {"y": 2.05, "size": [1.7, 1.7, 1.7]}) if x > 0.0 else B("hook_rail", -11.83, -2.6, 90, {"y": 1.95, "size": [1.7, 1.7, 1.7]})
	P("restaurant/pot_large", -10.95, -2.7, 92)


func _bakehouse() -> void:
	# benches down the middle, racks against the back, the back door shut
	for x: float in [-3.6, -1.35, 3.2]:
		P("restaurant/kitchentable_A_large", x, -21.0, 0)
	var t := 0.755
	P("flour_sack", -2.72, -21.05, 176, t)
	P("bakery_loaf", -1.86, -21.3, 0, t)
	P("bakery_baguette", -1.3, -20.6, 4, t)
	P("bakery_croissants", 2.6, -21.3, 0, t)
	P("pie_cherry", 3.45, -21.3, 0, t)
	P("bakery_buns", 2.6, -20.65, 180, t)
	P("bread_basket", 3.7, -20.55, 8, t)
	for e: Array in [[-6.6, 1], [5.0, 1]]:
		B("wd_rack", e[0], -23.33, 0, {"look": e[1]})
	_shelf(-6.6, -23.33, 0.0, 2.64, [["flour_sack", "bread_basket"], ["bakery_buns", "bakery_loaf", "pie_cherry"], ["bakery_loaf", "bakery_buns"], ["restaurant/pot_large"]])
	_shelf(5.0, -23.33, 0.0, 2.64, [["flour_sack", ""], ["pie_cherry", "bread_basket"], ["bakery_buns", "bakery_loaf"], ["restaurant/crate"]])
	for x: float in [-0.62, 0.62]:
		D("restaurant/door_B", x, -23.6, 0)
	P("stand_mixer", -4.6, -23.3, 0)
	P("stand_mixer", 0.4, -21.1, 0)
	pile(["flour_sack", "flour_sack", "flour_sack"], -9.9, -23.1, 5)
	pile(["flour_sack", "flour_sack"], -8.95, -23.1, 185)
	P("med_sack", -11.3, -23.3, 20)
	pile(["restaurant/crate", "restaurant/crate"], 2.35, -23.2, 4, 0.0, {"scale": 0.75})
	P("med_churn", 7.1, -23.4, 0)
	P("donut_tower", 1.15, -20.95, 0)
	P("trash_can", 7.05, -21.6, 0)
	B("wd_sign", 11.83, -22.2, 270, {"look": 2, "y": 2.72})
	k.starts(Vector2(0, 20.6), Vector2(-7.6, -19.9))


# Goods on a rack's shelves, bottom first: each list spread along one shelf. The rack is w wide (3 m) and h high at (x, z), turned by yaw.
func _shelf(x: float, z: float, yaw: float, h: float, rows: Array, w := 3.0, more := {}) -> void:
	var tops: Array = Shapes.rack_tops(h)
	for i in rows.size():
		var ids: Array = rows[i]
		var each := w / maxi(ids.size(), 1)
		for j in ids.size():
			if ids[j] == "":
				continue
			var at := Vector2(-w * 0.5 + each * (j + 0.5) + [0.03, -0.04, 0.02][(i + j) % 3], 0.02 * ((i * 3 + j) % 3 - 1)).rotated(-deg_to_rad(yaw))
			var m: Dictionary = more.duplicate()
			var s: Vector3 = k.size_of(ids[j])
			var turn_: float = yaw + [0.0, 6.0, -5.0, 3.0][(i + 2 * j) % 4]
			if minf(s.x, s.z) > 0.84 and not m.has("scale"):
				m["scale"] = 0.55
			elif s.z > 0.8 and s.x < s.z:
				turn_ += 90.0
			if "/jar_" in ids[j] or "/lid_" in ids[j] or ids[j] in ["restaurant/ketchup", "restaurant/mustard"]:
				D(ids[j], x + at.x, z + at.y, fposmod(turn_, 360.0), {"y": float(tops[i]) + 0.005})   # (nothing to hide as: they fill the shelf)
			else:
				P(ids[j], x + at.x, z + at.y, fposmod(turn_, 360.0), float(tops[i]) + 0.005, m)


# Over the ovens: what nobody has a place for.
func _loft() -> void:
	var y := UP + 0.005
	pile(["restaurant/crate", "restaurant/crate_potatoes"], -11.0, -17.1, 3, y, {"scale": 0.8})
	P("dungeon/barrel_small", -10.9, -15.8, 0, y)
	P("med_sack", -8.7, -17.2, 30, y)
	P("restaurant/pot_large", -4.5, -17.0, 12, y)
	P("restaurant/pot_large", -4.45, -15.95, 5, y)
	P("med_cauldron", -1.5, -15.9, 0, y)
	P("restaurant/crate_carrots", 1.5, -16.6, 90, y, {"scale": 0.8})
	P("med_sack", 4.4, -17.1, 100, y)
	P("dungeon/box_small", 10.85, -15.85, 30, y)   # (clear of the train's shelf on the wall: their corners stood in it)
	pile(["dungeon/box_small", "dungeon/box_small"], 10.9, -16.95, 4, y)
	P("med_casks", 6.0, -15.6, 180, y)


# The Hot Line: on the shelf high on the walls, right round the kitchen, the ovens and the bakehouse (one room to it: 23.69 m from wall to wall).
func _train() -> void:
	k.b("wd_train", 0.0, -12.0, 0, {"loose": true, "look": 1, "y": 3.75, "size": [3.9483, 1.0, 3.9483]})


func _pantry() -> void:
	# racks up to the joists: along the west wall, back to back down the middle, a low one in the north
	B("wd_rack", -23.3, -18.0, 90, {"look": 0, "size": [3.0, 1.4773, 1.1]})                  # 9 m long, 3.9 m high, 0.88 deep
	B("wd_rack", -18.2, -16.2, 90, {"look": 0, "size": [2.5, 1.4773, 1.1]})                  # 7.5 m
	B("wd_rack", -16.6, -23.33, 0, {"look": 0, "size": [1.5, 1.0, 1.1]})
	D("dungeon/ladder_iron", -18.2, -12.3, 0, {"size": [1.2, 1.31, 1.0]})
	D("dungeon/ladder_iron", -22.75, -13.0, 90, {"size": [1.2, 1.31, 1.0]})
	var h := 3.9
	_shelf(-23.3, -18.0, 90, h, [["restaurant/crate_potatoes", "restaurant/crate_onions", "restaurant/crate_carrots", "restaurant/crate_onions", "restaurant/crate_potatoes"],
			["restaurant/jar_A_large", "restaurant/jar_A_large", "", "restaurant/jar_B_large", "restaurant/jar_B_medium", "", "restaurant/jar_C_large", "restaurant/jar_C_medium"],
			["restaurant/pot_large", "flour_sack", "", "restaurant/pot_large", "restaurant/crate"],
			["dungeon/box_small", "", "restaurant/crate", "dungeon/box_small"],
			["", "restaurant/crate_buns", "flour_sack", ""]], 9.0)
	_shelf(-18.2, -16.2, 90, h, [["restaurant/crate_tomatoes", "restaurant/crate_lettuce", "restaurant/crate_tomatoes", "restaurant/crate_cheese"],
			["restaurant/jar_D_large", "restaurant/jar_D_medium", "", "restaurant/jar_A_large", "restaurant/ketchup", "restaurant/mustard"],
			["restaurant/crate_potatoes", "dungeon/plate_stack", "", "restaurant/pot_B"],
			["", "fruit_crate", "", "dungeon/box_small"],
			["", "restaurant/crate", "", ""]], 7.5)
	_shelf(-16.6, -23.33, 0, 2.64, [["restaurant/crate_ham", "restaurant/crate_buns", "restaurant/crate_ham"], ["fruit_crate", "", "bread_basket"], ["restaurant/jar_B_large", "restaurant/jar_D_large", "restaurant/jar_A_large"], ["dungeon/box_small", "", ""]], 4.5)
	# the floor: barrels and sacks by the south wall, a sack truck's load by the door
	P("dungeon/barrel_large", -23.0, -11.4, 0)
	P("dungeon/barrel_small", -23.3, -10.0, 50)
	P("med_sack", -18.68, -9.7, 185)
	P("med_sack", -17.87, -9.72, 176)
	P("med_casks", -13.4, -9.75, 180)
	pile(["restaurant/crate", "restaurant/crate_potatoes"], -16.0, -10.0, 4, 0.0, {"scale": 0.85})
	P("dungeon/box_large", -13.0, -17.0, 8)
	P("dungeon/box_small", -13.1, -15.9, 30)
	P("med_apples", -14.9, -14.6, 0)
	k.fx("dust", -20.6, F + 1.5, -16.5, {"scale": 1.2})


func _staff() -> void:
	# where they eat what the guests send back: a table, lockers, a sofa that has seen things
	P("dungeon/table_medium", -18.2, -4.6, 0)
	for e: Array in [[-18.2, -3.4, 180.0], [-18.3, -5.8, 0.0], [-19.4, -4.5, 90.0], [-16.9, -4.7, 262.0]]:
		P("dungeon/chair", e[0], e[1], e[2])
	P("restaurant/food_stew", -18.6, -4.35, 0, 0.755)
	P("furniture/couch_pillows", -23.05, -4.2, 90)
	P("furniture/table_low", -21.2, -4.1, 90)
	P("restaurant/fridge_A_decorated", -12.7, -8.0, 270)
	P("furniture/lamp_standing", -23.3, -5.95, 0)
	P("furniture/bed_single_A", -23.15, -7.7, 0)
	P("rocking_chair", -14.2, -1.2, 215)
	P("med_workbench", -16.0, -8.3, 0)
	D("furniture/shelf_B_large_decorated", -23.7, -4.2, 90, {"y": 1.75})
	D("dungeon/keyring_hanging", -12.25, -6.4, 270, {"y": 1.6})
	D("furniture/pictureframe_small_A", -18.3, -8.8, 0, {"y": 1.7, "size": [1.5, 1.5, 1.5]})
	D("furniture/pictureframe_medium", -16.4, -8.8, 0, {"y": 1.9})
	k.b("uc_runner", -18.2, -4.6, 90, {"loose": true, "look": 1, "size": [1.7, 1.0, 1.3]})
	P("bookcase_tall_hell", -23.5, -1.6, 90)
	for i in 5:                                                                               # aprons on their pegs
		B("hook_coat", -19.4 + 0.75 * i, -0.18, 180, {"y": 1.75, "size": [1.6, 1.6, 1.6]})
	for i in 3:
		P(["apron_bakers_stripe", "apron_bakers_gingham", "apron_bakers_stripe"][i], -19.4 + 1.5 * i, -0.45, 180, 0.86, {"fixed": true})
	P("dungeon/trunk_medium_A", -21.3, -0.75, 180)
	P("dungeon/trunk_medium_B", -20.4, -0.7, 170)
	P("dungeon/trunk_small_A", -21.3, -0.75, 188, 0.56)
	P("trash_can", -13.1, -6.5, 0)


func _freezer() -> void:
	# a wall of its own across the middle, open at both ends; racks; hams on hooks; a rink somebody made of a leak
	for sg: float in [-1.0, 1.0]:
		k.b("wd_wall", 18.0, -16.5 + sg * 0.0752, 0.0 if sg > 0.0 else 180.0, {"loose": true, "look": COLD, "size": [2.0, 1.2, 1.0]})
	k.take(18.0, -16.5, 6.0, 0.4, 0.0, "the cold store's inner wall")
	B("wd_rack", 18.6, -23.32, 0, {"look": 2, "size": [2.0, 1.0, 1.1]})
	B("wd_rack", 23.3, -18.6, 270, {"look": 2, "size": [1.5, 1.0, 1.1]})
	B("wd_rack", 23.3, -12.6, 270, {"look": 2, "size": [1.5, 1.0, 1.1]})
	B("wd_rack", 17.0, -9.68, 180, {"look": 2, "size": [1.5, 1.0, 1.1]})
	_shelf(18.6, -23.32, 0, 2.64, [["restaurant/crate_steak", "restaurant/crate_ham", "restaurant/crate_steak", "restaurant/crate"], ["cake_layer", "", "restaurant/food_ingredient_ham", "restaurant/food_ingredient_ham"], ["restaurant/crate_cheese", "restaurant/crate", "", "restaurant/crate"], ["", "dungeon/box_small", "restaurant/crate", ""]], 6.0)
	_shelf(23.3, -18.6, 270, 2.64, [["restaurant/crate_ham", "", "restaurant/crate_steak"], ["restaurant/food_ingredient_ham", "", "cake_layer"], ["restaurant/crate_lettuce", "restaurant/crate_cheese", "restaurant/crate_carrots"], ["restaurant/crate", "", "restaurant/crate"]], 4.5)
	_shelf(23.3, -12.6, 270, 2.64, [["restaurant/crate_steak", "restaurant/crate", "restaurant/crate_ham"], ["cake_layer", "", "restaurant/food_ingredient_ham"], ["fruit_crate", "", "beach_cooler"], ["", "restaurant/crate", "dungeon/box_small"]], 4.5)
	_shelf(17.0, -9.68, 180, 2.64, [["restaurant/crate_lettuce", "restaurant/crate_cheese", "restaurant/crate_steak"], ["restaurant/crate_ham", "", "restaurant/crate"], ["beach_cooler", "", "restaurant/crate_steak"], ["", "restaurant/crate", ""]], 4.5)
	# the meat rail: a steel bar under the ceiling each side of the wall, hooks on it, some with a ham
	for z: float in [-19.2, -13.4]:
		_block(18.0, F + 3.36, z, 7.0, 0.07, 0.07, "#9aa3ab")
		for x: float in [15.2, 18.0, 20.8]:
			_block(x, F + 3.48, z, 0.05, 0.24, 0.05, "#7d868e")
		for i in 7:
			B("hook_ceiling", 15.0 + 1.0 * i, z, 90, {"y": 2.72})
	for e: Array in [[16.0, -19.2], [18.0, -19.2], [19.0, -19.2], [15.0, -13.4], [17.0, -13.4], [20.0, -13.4]]:
		var side := Vector2(0.31, 0.0).rotated(-deg_to_rad(90.0 * (int(e[0]) % 2)))   # (it stands on its flank: tipped up, that is beside the hook)
		P("restaurant/food_ingredient_ham", e[0] + side.x, e[1] + side.y, 0, 2.27, {"fixed": true})
		k.pieces[-1]["rot"] = [0, 90 * (int(e[0]) % 2), 90]
	pile(["restaurant/crate", "restaurant/crate_ham"], 13.3, -18.6, 5, 0.0, {"scale": 0.85})
	pile(["restaurant/crate", "restaurant/crate_steak"], 13.2, -17.2, 92, 0.0, {"scale": 0.85})
	P("dungeon/barrel_large", 13.2, -9.95, 0)
	P("dungeon/barrel_small", 13.0, -15.2, 0)
	P("beach_cooler", 16.0, -15.7, 4)
	P("snowman_demon", 22.9, -22.9, 225)
	k.pieces.append({"type": "ice", "pos": [18.4, F, -20.9], "size": [4.6, 0.03, 2.4], "oval": true})
	B("wd_sign", 11.83, -12.0, 270, {"look": 2, "y": 2.72})
	k.fx("steam", 13.0, F + 0.1, -12.0, {"scale": 1.2, "amount": 0.6})
	k.fx("steam", 21.5, F + 0.1, -10.2, {"scale": 1.0, "amount": 0.5})


func _dishes() -> void:
	# sinks along the east wall, what is dirty comes in by the kitchen door, what is clean goes on the racks
	for z: float in [-6.6, -4.35]:
		P("restaurant/kitchentable_sink_large", 23.05, z, 270)
	P("restaurant/kitchentable_A", 23.05, -2.45, 270)
	var t := 0.755
	P("restaurant/dishrack_plates", 23.0, -2.4, 90, t)
	P("restaurant/kitchentable_A_large", 18.0, -5.0, 0)
	P("restaurant/kitchentable_A_large", 18.0, -3.5, 0)
	pile(["restaurant/plate_dirty", "restaurant/plate_dirty", "restaurant/plate_dirty"], 17.25, -5.3, 0, t)
	P("restaurant/plate_dirty", 18.0, -5.2, 0, t)
	P("restaurant/bowl_dirty", 18.75, -5.25, 0, t)
	P("restaurant/bowl_dirty", 17.25, -3.9, 0, t)
	P("restaurant/dishrack", 18.45, -3.3, 90, t)
	P("restaurant/pot_large", 17.95, -2.2, 4, 0.0)
	B("wd_rack", 14.6, -8.33, 0, {"look": 1, "size": [1.2, 1.0, 1.0]})
	_shelf(14.6, -8.33, 0, 2.64, [["restaurant/pot_large", "restaurant/pot_large", "restaurant/pot_large"], ["dungeon/plate_stack", "dungeon/plate_stack", "dungeon/plate_stack"], ["restaurant/pot_B", "restaurant/pan_A", ""], ["restaurant/pot_large", "", "restaurant/crate"]], 3.6)
	B("wd_rack", 18.4, -8.33, 0, {"look": 1, "size": [1.0, 1.0, 1.0]})
	_shelf(18.4, -8.33, 0, 2.64, [["restaurant/dishrack"], ["dungeon/plate_stack", "dungeon/plate_stack", ""], ["restaurant/lid_large", "restaurant/pot_B"], ["dungeon/box_small", ""]], 3.0)
	P("wheelie_bin", 23.4, -0.75, 200)
	P("wheelie_bin", 22.5, -0.7, 170)
	P("trash_bag_pile", 20.7, -0.95, 180)
	P("trash_can", 13.0, -1.0, 0)
	P("med_bucket", 21.4, -7.0, 30)
	pile(["restaurant/crate", "restaurant/crate"], 13.1, -2.2, 0, 0.0, {"scale": 0.7})
	for z: float in [-6.6, -4.35]:
		k.fx("steam", 22.9, F + 1.0, z, {"scale": 0.8})
	k.fx("bubbles", 22.9, F + 0.95, -5.5, {"scale": 0.7})


# --- the pass

func _pass() -> void:
	for i in 4:
		D("restaurant/kitchencounter_straight_%s" % ["A", "B", "B", "A"][i], -2.25 + 1.5 * i, 0.0, 180, {"color": "#8d5b4c"})   # (doors and drawers to the cooks)
	var t := 0.755
	for e: Array in [["restaurant/food_dinner", -2.5, -0.3], ["restaurant/food_dinner", -1.6, 0.25], ["restaurant/food_burger", -0.6, -0.2], ["restaurant/food_stew", 0.35, 0.3], ["restaurant/food_dinner", 1.2, -0.25], ["restaurant/food_vegetableburger", 2.2, 0.2]]:
		P(e[0], e[1], e[2], 0, t)
	P("restaurant/menu", 0.35, -0.45, 0, t)   # (read by the guests)
	B("wd_sign", 0.0, 0.16, 0, {"look": 0, "y": 3.62, "size": [1.12, 1.12, 1.0]})
	k.light(0.0, F + 4.3, 1.6, "#ff4a30", 7.5, 1.7)
	


# --- the front of the house

# A round table laid for `chairs` (yaws from its middle), at (x, z).
func _table(x: float, z: float, id: String, seats: Array, dish := "restaurant/plate", y := 0.0, chair := "dungeon/chair") -> void:
	P(id, x, z, 0, y)
	var s: Vector3 = k.size_of(id)
	var r := s.x * 0.5
	for i in seats.size():
		var a := deg_to_rad(seats[i])
		var d := Vector2(sin(a), cos(a))
		P(chair, x + d.x * (r + 0.34), z + d.y * (r + 0.34), fposmod(seats[i] + 180.0 + [0.0, 9.0, -7.0][i % 3], 360.0), y)
		if r > 0.6:
			P(dish, x + d.x * (r - 0.4), z + d.y * (r - 0.4), 0, y + s.y + 0.005)


func _dining() -> void:
	for i in 4:
		B("uc_runner", 0, 2.6 + 3.0 * i, 0, {"look": 0 if i in [1, 2] else 1})
	var t := 0.755
	# set tables, big and small, none of them quite in line; two parties at dinner, one gone, the rest laid
	_table(-4.5, 4.0, "restaurant/table_round_B", [90, 180, 270], "restaurant/food_dinner")
	_table(4.5, 4.4, "restaurant/table_round_B", [90, 180, 270], "restaurant/plate")
	_table(-4.7, 9.6, "restaurant/table_round_B", [0, 90, 270], "restaurant/plate")
	_table(4.7, 9.8, "restaurant/table_round_B", [90, 180, 270], "restaurant/plate_dirty")
	_table(8.6, 7.2, "dungeon/table_medium_tablecloth", [0, 180], "restaurant/plate")
	_table(-9.2, 10.4, "dungeon/table_medium_tablecloth", [0, 180], "restaurant/plate")
	for e: Array in [[-4.5, 4.0], [4.5, 4.4], [-4.7, 9.6], [4.7, 9.8]]:
		P("dungeon/candle_triple", e[0], e[1], 20, t)
	P("dungeon/bottle_A_labeled_brown", 5.12, 3.78, 0, t)
	P("dungeon/bottle_A_labeled_green", 9.14, 7.0, 0, t)
	P("restaurant/menu", 8.04, 7.3, 180, t)
	# the hearth under the balcony, two armchairs at it; the sweet trolley; a dresser with the good plates
	B("uc_hearth", -11.22, 6.2, 90)
	P("med_throne", -9.5, 4.5, 300)
	P("med_throne", -9.4, 7.7, 245)
	P("furniture/table_small", -9.3, 6.1, 0)
	P("med_tankard", -9.3, 6.1, 0, t)
	P("furniture/cabinet_medium", 6.0, 14.35, 180)
	P("cake_tiered", 5.7, 14.35, 0, t)
	P("furniture/cabinet_medium", -6.2, 14.35, 180)
	P("dungeon/plate_stack", -6.58, 14.35, 0, t)
	_table(9.0, 12.4, "dungeon/table_medium_tablecloth", [90, 270], "restaurant/food_stew")
	for x: float in [-1.75, 1.75]:
		P("med_candles", x, 2.45, 0)   # (nearer the pass an angel gets stuck between it and them)
		P("med_candles", x, 7.2, 0)
		P("acre_urn", x * 1.95, 14.3, 0)
	for e: Array in [["cutlery_fork", 7.0], ["cutlery_knife", 8.0]]:                         # the arms of the house
		P(e[0], 11.82, e[1], 0, 2.95, {"fixed": true})
		k.pieces[-1]["rot"] = [0, 0, 90]
	P("furniture/table_small", 6.55, 0.75, 0)
	P("cupcake_giant", 6.55, 0.75, 0, t)
	P("furniture/table_small", -6.55, 0.75, 0)
	P("dungeon/plate_stack", -6.55, 0.75, 0, t)
	for e: Array in [[-4.5, 4.5], [4.5, 4.5], [-4.5, 10.5], [4.5, 10.5]]:
		var at := _hang("hell_chandelier", e[0], e[1], 2.2, 1.215)
		k.light(at.x, F + at.y - 0.25, at.z, AMBER, 9.0, 2.6)
	for e: Array in [[11.83, 1.0, 270.0], [11.83, 7.5, 270.0], [-6.2, 14.83, 180.0], [6.2, 14.83, 180.0], [4.85, 0.17, 0.0], [-4.85, 0.17, 0.0]]:
		B("sconce_modern_shade", e[0], e[1], e[2], {"y": 1.85, "size": [1.3, 1.3, 1.3]})
	D("furniture/pictureframe_large_B", 11.8, 13.85, 270, {"y": 1.6, "size": [1.3, 1.3, 1.3]})
	D("furniture/pictureframe_medium", -11.8, 9.6, 90, {"y": 1.5, "size": [1.3, 1.3, 1.3]})
	# the dumbwaiter's shaft in the corner: paneled outside, a hatch at the foot of it in the kitchen, another on the balcony
	_side(true, 1.5, -12.0, -10.5, 0.0, 5.3, DINING, F, false)
	_side(false, -10.5, 0.0, 1.5, 90.0, 5.3, DINING, F, false)
	_block(-10.42, F + 3.2, 1.58, 0.5, 6.4, 0.5, "#47261a")
	k.b("wd_opening", -11.92, 0.75, 270, {"loose": true, "look": 5, "y": UP, "size": [0.5, 0.76, 1.0]})
	_block(-11.25, F + 5.36, 0.75, 1.72, 0.12, 1.72, "#47261a")
	k.light(-11.25, F + 1.6, 0.75, EMBER, 2.4, 0.7)


func _balcony() -> void:
	var y := UP
	for i in 3:                                                                               # the railings
		B("gilt_balustrade", -12.0, 3.253 + 3.5 * i, 90, {"look": 2, "y": y, "size": [1.1667, 1.0, 1.0]})
	B("gilt_balustrade", -13.72, 12.0, 0, {"look": 2, "y": y, "size": [0.98, 1.0, 1.0]})
	B("gilt_balustrade", -22.4, 12.0, 0, {"look": 2, "y": y, "size": [1.06, 1.0, 1.0]})
	B("gilt_balustrade", -21.0, 3.12, 0, {"look": 2, "y": y})
	B("gilt_balustrade", -22.62, 1.55, 90, {"look": 2, "y": y, "size": [0.95, 1.0, 1.0]})
	_table(-14.6, 4.2, "restaurant/table_round_B", [0, 180], "restaurant/plate", y, "dungeon/chair")
	_table(-14.6, 9.2, "restaurant/table_round_B", [90, 270], "restaurant/food_dinner", y, "dungeon/chair")
	for z: float in [4.2, 9.2]:
		P("dungeon/candle_triple", -14.6, z, 0, y + 0.755)
	P("dungeon/table_medium_tablecloth", -20.9, 6.85, 0, y)
	P("dungeon/table_medium_tablecloth", -20.9, 8.36, 0, y)
	for e: Array in [[-22.0, 6.7, 90.0], [-22.0, 8.5, 90.0], [-19.8, 6.8, 270.0], [-19.8, 8.4, 262.0]]:
		P("restaurant/chair_A", e[0], e[1], e[2], y)
	for e: Array in [["restaurant/food_dinner", 6.7], ["dungeon/candle_triple", 7.6], ["restaurant/food_dinner", 8.6]]:
		P(e[0], -20.9, e[1], 0, y + 0.755)
	P("bookcase_tall_hell", -19.0, 0.42, 0, y)
	P("bookcase_tall_hell", -17.6, 0.42, 0, y)
	P("med_candles", -23.2, 10.9, 0, y)
	k.b("uc_runner", -18.0, 10.36, 0, {"loose": true, "look": 1, "y": y})
	for e: Array in [[-23.83, 6.2, 90.0], [-23.83, 9.4, 90.0], [-16.3, 0.17, 0.0]]:
		B("sconce_modern_shade", e[0], e[1], e[2], {"y": y + 1.75, "size": [1.3, 1.3, 1.3]})
	var at := _hang("hell_chandelier", -18.0, 6.0, 1.7, 1.215, true)
	k.light(at.x, F + at.y + 1.0, at.z, AMBER, 9.0, 2.4)
	D("furniture/pictureframe_large_A", -23.8, 7.8, 90, {"y": y + 1.5, "size": [1.4, 1.4, 1.4]})


func _wine() -> void:
	D("dungeon/stairs_narrow", -21.0, 1.5, 270)
	for z: float in [6.2, 8.8]:
		B("uc_wine_rack", -23.5, z, 90)
	for z: float in [3.6, 6.2, 8.8]:
		B("uc_wine_rack", -12.5, z, 270, {"look": 1 if z > 8.0 else 0})
	B("uc_wine_rack", -18.0, 5.3, 0)
	B("uc_wine_rack", -18.0, 5.9, 180, {"look": 1})
	B("uc_wine_rack", -15.6, 5.3, 0, {"look": 1})
	B("uc_wine_rack", -15.6, 5.9, 180)
	P("med_casks", -22.6, 11.3, 180)
	P("med_casks", -20.8, 11.3, 180)
	P("dungeon/keg", -18.6, 10.9, 180)
	P("dungeon/barrel_small", -17.35, 11.3, 0)
	P("dungeon/table_small", -20.6, 7.6, 0)
	P("dungeon/stool", -21.4, 7.7, 0)
	P("dungeon/stool", -19.8, 7.9, 0)
	P("dungeon/barrel_large", -15.4, 7.6, 0)
	P("dungeon/barrel_small", -18.42, 0.9, 0)
	P("dungeon/barrel_small", -17.45, 0.95, 40)
	P("dungeon/box_small", -13.0, 0.95, 8)
	P("dungeon/bottle_A_labeled_green", -20.75, 7.75, 40, 0.755)   # somebody is trying the bad year
	P("med_tankard", -20.35, 7.4, 200, 0.755)
	P("dungeon/box_large", -13.1, 10.7, 6)
	P("dungeon/box_small", -13.1, 10.7, 24, 1.13)
	P("dungeon/box_small", -14.6, 11.2, 344)
	P("fruit_crate", -23.3, 2.3, 90)
	P("med_casks", -15.6, 2.4, 0)
	P("med_handcart", -18.0, 2.9, 80)
	for e: Array in [[-23.83, 3.8, 90.0], [-23.83, 10.6, 90.0], [-15.2, 11.83, 180.0], [-12.17, 11.0, 270.0]]:
		if e[1] < 11.5:
			B("sconce_medieval_candles", e[0], e[1], e[2], {"y": 1.5, "size": [1.2, 1.2, 1.2]})
	k.light(-16.0, F + 2.2, 3.0, AMBER, 7.5, 1.9)
	k.light(-20.6, F + 2.2, 7.6, AMBER, 7.0, 1.9)
	k.light(-14.6, F + 2.2, 9.2, AMBER, 6.0, 1.7)


func _stairs() -> void:
	B("uc_stair", -18.0, 14.76, 0, {"look": 1})
	P("bench", -18.0, 22.9, 180)
	P("furniture/table_low", -18.0, 21.3, 0)
	P("dungeon/candle_triple", -18.5, 21.4, 30, 0.385)
	P("med_throne", -20.6, 21.2, 100)
	P("med_throne", -15.4, 21.5, 260)
	P("furniture/lamp_standing", -23.3, 23.3, 0)
	P("furniture/lamp_standing", -12.8, 23.3, 0)
	P("bookcase_tall_hell", -23.55, 18.4, 90)
	P("bookcase_tall_hell", -23.55, 19.7, 90)
	P("furniture/cactus_medium_A", -23.2, 16.6, 0)
	P("med_candles", -12.75, 18.3, 0)
	P("dungeon/trunk_large_A", -22.9, 13.4, 90)
	P("dungeon/trunk_medium_C", -22.9, 13.4, 80, 0.755)
	var at := _hang("hell_chandelier", -18.0, 18.0, 2.0, 1.215, true)
	k.light(at.x, F + at.y - 0.3, at.z, AMBER, 9.0, 2.4)
	k.b("uc_runner", -18.0, 19.1, 0, {"loose": true, "look": 0})
	for e: Array in [[-23.83, 15.4, 90.0], [-23.83, 21.4, 90.0], [-12.17, 16.2, 270.0], [-20.0, 23.83, 180.0], [-16.0, 23.83, 180.0]]:
		B("sconce_modern_shade", e[0], e[1], e[2], {"y": 1.85, "size": [1.3, 1.3, 1.3]})
	D("furniture/pictureframe_large_B", -18.0, 23.76, 180, {"y": 1.55, "size": [1.7, 1.7, 1.7]})


func _foyer() -> void:
	# in off the street (the street door is shut: you are staying for dinner), a desk, a card with tonight's specials
	for x: float in [-0.62, 0.62]:
		D("restaurant/door_B", x, 23.62, 180, {"color": "#7a3b30"})
	_block(0.0, F + 2.2, 23.72, 2.7, 0.16, 0.24, "#b98a3a")
	P("med_lectern", 3.25, 16.1, 180)
	B("wd_sign", 6.15, 15.17, 0, {"look": 1, "y": 0.55})
	P("bench", -5.6, 23.2, 180)
	P("bench", 5.2, 23.2, 180)
	P("med_throne", 6.7, 19.4, 272)
	P("furniture/lamp_standing", -3.7, 23.3, 0)
	P("furniture/lamp_standing", 3.3, 23.3, 0)
	P("furniture/cactus_medium_A", 6.75, 21.6, 0)
	P("furniture/cactus_medium_A", -6.75, 21.6, 40)
	B("hell_brazier", -4.2, 16.0, 0)
	P("med_throne", -6.7, 19.4, 88)
	k.b("uc_runner", 0, 21.9, 0, {"loose": true, "look": 1})
	k.b("uc_runner", 0, 18.9, 0, {"loose": true, "look": 0})
	k.b("uc_runner", 0, 15.9, 0, {"loose": true, "look": 0})
	for x: float in [-3.0, 3.0]:
		var at := _hang("hell_chandelier", x, 19.5, 1.4, 1.215)
		k.light(at.x, F + at.y - 0.35, at.z, AMBER, 7.0, 1.6)
	for e: Array in [[-7.33, 17.2, 90.0], [7.33, 17.2, 270.0], [-7.33, 22.4, 90.0], [7.33, 22.4, 270.0]]:
		B("sconce_modern_shade", e[0], e[1], e[2], {"y": 1.85, "size": [1.3, 1.3, 1.3]})


func _cloaks() -> void:
	for x: float in [-11.4, -10.65, -8.85, -8.1]:
		B("hook_coat", x, 15.18, 0, {"y": 1.8, "size": [1.6, 1.6, 1.6]})
	P("dungeon/trunk_large_B", -11.2, 16.0, 88)
	P("dungeon/trunk_large_C", -8.4, 16.0, 180)
	P("weaponrack_armed", -9.72, 15.6, 0)                   # what the guests hand in at the door
	P("dungeon/trunk_medium_B", -8.2, 17.6, 272)
	P("dungeon/trunk_large_A", -11.2, 18.6, 90)
	P("dungeon/trunk_small_C", -11.2, 18.9, 90, 0.755)
	B("wd_rack", -9.9, 23.4, 180, {"look": 0, "size": [1.2, 0.83, 0.9]})
	_shelf(-9.9, 23.4, 180, 2.19, [["dungeon/trunk_medium_C", "dungeon/trunk_small_B"], ["winter_present_box", "dungeon/trunk_small_B"], ["winter_present_tall", ""]], 3.6)
	P("furniture/chair_stool_wood", -8.2, 21.9, 0)
	P("winter_present_round", -8.3, 16.0, 20, 0.755)
	k.light(-9.75, F + 2.9, 19.5, AMBER, 7.0, 1.7)
	for e: Array in [[-7.67, 17.0, 270.0], [-11.83, 23.0, 90.0]]:
		B("sconce_modern_shade", e[0], e[1], e[2], {"y": 1.8, "size": [1.3, 1.3, 1.3]})


func _bar() -> void:
	# the counter runs down the east side, bottles behind it
	for i in 6:
		D("restaurant/kitchencounter_straight_%s" % ["A", "B"][i % 2], 21.0, 3.75 + 1.5 * i, 90, {"color": "#6b3a30", "size": [1.0, 1.35, 0.62]})   # (...and to the barkeeper)
	for z: float in [4.2, 7.5, 10.8]:
		B("uc_wine_rack", 23.55, z, 270, {"look": 0 if z != 7.5 else 1})
	_block(23.55, F + 2.2, 7.5, 0.5, 0.1, 9.4, "#47261a")
	var t := 1.02
	for e: Array in [["dungeon/bottle_A_labeled_brown", 21.0, 4.0], ["med_tankard", 20.8, 5.1], ["med_tankard", 20.85, 8.3], ["dungeon/bottle_A_labeled_brown", 21.05, 10.7]]:
		P(e[0], e[1], e[2], 100, t)
	for i in 6:
		P("restaurant/chair_stool", 19.7 + 0.08 * (i % 2), 3.75 + 1.5 * i, 0)
	P("dungeon/keg", 22.9, 1.35, 270)
	P("dungeon/barrel_small", 21.5, 1.0, 0)
	P("dungeon/box_small", 23.2, 13.9, 6)
	for e: Array in [[14.6, 6.4], [16.6, 12.4], [17.2, 8.8], [15.2, 2.0]]:
		P("restaurant/table_round_A_small", e[0], e[1], 0)
		for a: float in ([0.0, 180.0] if e[0] > 16.8 else [90.0, -90.0]):   # (no turn past 360: the game cuts it off there)
			P("restaurant/chair_B", e[0] + sin(deg_to_rad(a)) * 0.95, e[1] + cos(deg_to_rad(a)) * 0.95, a + 180.0)
		P("dungeon/candle_triple", e[0], e[1], a_little(e[0]), 0.755)
	P("med_candles", 12.9, 14.2, 0)
	for i in 5:
		D(["dungeon/shelf_small_candles", "furniture/shelf_B_small_decorated"][i % 2], 23.68, 3.4 + 2.05 * i, 270, {"y": 2.42}) if i % 2 == 1 else null
	P("band_synth", 12.75, 7.5, 90)
	B("neon_sign", 12.17, 7.5, 90, {"look": 0, "y": 2.2})
	k.light(13.2, F + 2.7, 7.5, "#ff5aa8", 5.0, 0.9)
	for z: float in [4.5, 10.5]:
		var at := _hang("hell_chandelier", 16.5, z, 1.4, 1.215)
		k.light(at.x, F + at.y - 0.3, at.z, AMBER, 7.5, 1.8)
	for z: float in [4.5, 10.5]:
		k.light(21.6, F + 2.6, z, AMBER, 6.5, 1.5)
	for e: Array in [[16.9, 0.17, 0.0], [19.6, 0.17, 0.0], [14.0, 14.83, 180.0], [21.8, 14.83, 180.0], [23.83, 2.6, 270.0], [23.83, 12.6, 270.0]]:
		B("sconce_modern_shade", e[0], e[1], e[2], {"y": 1.85, "size": [1.3, 1.3, 1.3]})
	D("furniture/pictureframe_large_A", 18.3, 0.2, 0, {"y": 1.55, "size": [1.4, 1.4, 1.4]})


func a_little(x: float) -> float:
	return fposmod(x * 137.0, 360.0)


func _lounge() -> void:
	B("wd_stage", 22.1, 19.5, 270)
	var y := 0.425
	P("band_harpsichord", 22.5, 17.6, 240, y)
	P("band_bass", 22.6, 19.3, 270, y)
	P("band_bassdrum", 22.5, 21.2, 270, y)
	P("band_snare", 21.7, 21.3, 270, y)
	P("band_trumpet", 21.6, 20.1, 200, y)
	P("band_accordion", 21.4, 18.6, 250, y)
	for e: Array in [[10.2, 22.4], [13.8, 16.9], [14.4, 22.0], [17.0, 19.4], [10.0, 17.4]]:
		P("restaurant/table_round_A_small", e[0], e[1], 0)
		for a: float in [0.0, 180.0]:
			P("restaurant/chair_B", e[0] + sin(deg_to_rad(a)) * 0.95, e[1] + cos(deg_to_rad(a)) * 0.95, a + 180.0)
		if e[1] > 19.0:
			P("dungeon/candle_triple", e[0], e[1], a_little(e[0]), 0.755)
	P("med_tankard", 13.6, 16.8, 30, 0.755)
	P("dungeon/bottle_A_labeled_brown", 14.05, 17.15, 210, 0.755)
	P("med_tankard", 9.85, 17.5, 250, 0.755)
	P("furniture/couch_pillows", 17.0, 23.05, 180)
	P("furniture/table_low", 17.0, 21.75, 0)
	P("restaurant/plate_dirty", 17.3, 21.75, 0, 0.385)
	P("furniture/cactus_medium_B", 23.2, 15.8, 0)
	# the show: pull the cord by the stage
	B("power_lever_floor_medieval", 19.2, 23.0, 200, {"power": 2})
	_hang("disco_ball", 16.4, 19.5, 1.0, 0.05, false, {"power": 2, "power_start": "off"})   # (under the boss)
	k.fx("notes", 22.0, F + 1.7, 19.5, {"scale": 1.3, "power": 2, "power_start": "off"})
	for e: Array in [["#ff4d6a", 18.2], ["#ffd27a", 20.8]]:
		k.pieces.append({"type": "light", "pos": [19.6, 3.9, e[1]], "color": e[0], "range": 6.0, "energy": 2.6, "always": true, "power": 2, "power_start": "off"})
	k.light(21.2, F + 1.4, 19.5, AMBER, 5.0, 1.6)
	var at := _hang("hell_chandelier", 11.8, 19.5, 1.5, 1.215)
	k.light(at.x, F + at.y - 0.3, at.z, AMBER, 8.0, 2.0)
	for e: Array in [[7.67, 16.6, 90.0], [7.67, 22.6, 90.0], [12.2, 23.83, 180.0], [16.6, 23.83, 180.0], [13.4, 15.17, 0.0]]:
		B("sconce_modern_shade", e[0], e[1], e[2], {"y": 1.85, "size": [1.3, 1.3, 1.3]})
	D("furniture/pictureframe_large_B", 14.4, 23.77, 180, {"y": 1.55, "size": [1.4, 1.4, 1.4]})
