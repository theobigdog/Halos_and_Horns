# Take a Number: hell's waiting room, all indoors, 50 x 42 m. Writes the map file; "-- --ship" writes maps/take_a_number.json, "--rough" leaves
# the clutter out.
#   godot --headless --path . -s res://tools/new_maps/take_a_number.gd [-- --ship]
# North is -z. In front, the tidy half: three waiting rooms side by side, the same room three times (glass between them, open at both ends of it),
# south of them the snack corner, the entrance (the angels' start) and complaints. Across the whole building a counter, 42 m of it, with a staff
# door past each end. Behind it the messy half, twice as high: cubicles, the files, the mail room (the demons' start); over the files, up two
# stairs, Management behind its glass.
# Hatches: BOTH teams, crouching, two flaps in the counter and the big pigeonhole between files and mail room. Demons only: five document slots in
# the counter, and the air duct under Management's floor, from one stair to the other. The EXIT in the third room comes out at the entrance.
# The loose things in the waiting rooms are dealt anew each round (a prop's "deal": map_deal.gd).
# take_a_number_cut is the same map without its ceilings, for a look from above. Every place and number is a first guess. Not used by the game.
extends SceneTree

const Room = preload("res://scripts/office_room.gd")
const F := 0.02                  # top of every floor
const LOW := 4.2                 # the ceiling of the front half
const HIGH := 6.4                # ...and of the back half
const DECK := 3.2                # Management's floor, over the floor
const HALF := Vector2(25.0, 21.0)
const BACK := -4.9               # the counter's back, and where the high half ends
const FRONT := -4.0              # the counter's front
const LINE := 9.0                # waiting rooms | the front row
const FILES := [-7.0, 8.0]       # cubicles | files | mail room
const GLASS := 8.3               # waiting room 1 | 2 | 3
const ROOMS := [-16.65, 0.0, 16.65]   # their middles
const SHRINE := Vector2(-15.4, -12.3)
# looks of walls
const PUTTY := 0
const STRIPE := 1
const GRAY := 2
const TILE := 3
const OVER := 4                  # (over the counter: no skirting)
const OVER_GRAY := 5
const TUBE := "#eef2e2"          # the ceiling's tubes
const LAVA := "#ff8a3a"          # through the windows

var k: RefCounted
var gaps := []                   # openings: [along x?, the line, its middle on it, how wide the piece is, "opening" / "hatch" / "vent"]
var chair := "yard_chair_red"


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Take a Number", 25.8, 8, {"time": "day", "weather": "clear", "backdrop": "hellscape",
			"ceiling": 12, "ground_color": "#3a2a26", "wall_color": "#4a3a34"})
	k.floors = func(_x: float, _z: float) -> float: return F
	if k.PropLib.TYPES.has("waiting_chair"):
		chair = "waiting_chair"
	_plan()
	_counter()
	_waiting()
	_front_row()
	_back()
	if not "--rough" in OS.get_cmdline_user_args():
		_clutter()
	k.shrine(SHRINE.x, SHRINE.y, 0.03)
	k.finished = true
	k.save("take_a_number")
	if not "--ship" in OS.get_cmdline_user_args():
		_cut()
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


func _cut() -> void:
	k.pieces = k.pieces.filter(func(p: Dictionary) -> bool: return not (p.get("kind", "") == "tn_ceiling" or p.has("top"))).duplicate(true)
	for x in [-16.0, 0.0, 16.0]:
		for z in [-13.0, 2.0, 15.0]:
			k.light(x, 11.0, z, "#e6e2dc", 22.0, 4.0)
	k.said = []
	k.save("take_a_number_cut")


# --- small helpers

func has(kind: String) -> bool:
	return k.HB.KINDS.has(kind)


func _block(x: float, y: float, z: float, w: float, h: float, d: float, color: String, more := {}) -> void:   # (y: its middle)
	var p := {"type": "block", "pos": k._at(x, y, z), "size": [snappedf(w, 0.001), snappedf(h, 0.001), snappedf(d, 0.001)], "color": color}
	p.merge(more)
	k.pieces.append(p)


func P(id: String, x: float, z: float, yaw := -1.0, y := 0.0, more := {}) -> void:
	k.prop(id, x, z, yaw, y, more)


func B(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	if not has(kind):
		return
	var q := {"loose": true}
	q.merge(more, true)
	k.b(kind, x, z, yaw, q)
	if float(more.get("y", 0.0)) < 1.0 and not more.get("flat", false):
		var s: Vector3 = k.HB.size(kind) * (k.MapData.vec(more["size"]) if more.has("size") else Vector3.ONE)
		k.take(x, z, s.x, s.z, yaw, kind)


# A spotlight at `from` on `to`: light where it is wanted, none on the ceiling and none through a wall into the next room.
func _beam(from: Vector3, to: Vector3, color: String, angle: float, reach: float, energy: float, more := {}) -> void:
	var d := (to - from).normalized()
	var p := {"type": "light", "pos": k._at(from.x, from.y, from.z), "rot": [snappedf(rad_to_deg(asin(d.y)), 0.1), snappedf(rad_to_deg(atan2(-d.x, -d.z)), 0.1) if absf(d.y) < 0.999 else 0.0, 0],
			"color": color, "range": reach, "energy": energy, "spot": true, "angle": angle, "always": true}
	p.merge(more)
	k.pieces.append(p)


# --- the shell

# An opening in the line between two rooms: `clear` m wide. along x: the line runs along x at z = `line`.
func _gap(along_x: bool, line: float, mid: float, clear: float, what := "opening") -> void:
	gaps.append([along_x, line, mid, {"opening": clear + 0.6, "hatch": 2.4, "vent": 1.5}[what], what])
	var deep := 3.0 if what == "opening" else 2.4
	k.take(mid if along_x else line, line if along_x else mid, clear + 0.2 if along_x else deep, deep if along_x else clear + 0.2, 0.0, "a doorway" if what == "opening" else "a " + what)


# One side of a wall: from a to b along its line, facing `yaw`, from y0 up h, its openings cut (only when it stands on the floor).
func _side(along_x: bool, line: float, a: float, b: float, yaw: float, h: float, look: int, y0 := 0.0) -> void:
	var q := gaps.filter(func(g: Array) -> bool: return y0 < 0.1 and g[0] == along_x and absf(float(g[1]) - line) < 0.01 and float(g[2]) > a and float(g[2]) < b)
	q.sort_custom(func(l: Array, r: Array) -> bool: return l[2] < r[2])
	var at := a
	for g: Array in q:
		var g0: float = float(g[2]) - float(g[3]) * 0.5
		if g0 < at - 0.01 or g0 + float(g[3]) > b + 0.01:
			k.said.append("an opening at %.1f on line %.1f does not fit between %.1f and %.1f" % [g[2], line, at, b])
		if g0 - at > 0.05:
			_wall("tn_wall", along_x, line, (at + g0) * 0.5, g0 - at, yaw, h, look, y0)
		_wall("tn_" + str(g[4]), along_x, line, g[2], g[3], yaw, h, look, y0)
		at = g0 + float(g[3])
	if b - at > 0.05:
		_wall("tn_wall", along_x, line, (at + b) * 0.5, b - at, yaw, h, look, y0)


const OUT := {0.0: 1.0, 180.0: -1.0, 90.0: 1.0, 270.0: -1.0}

func _wall(kind: String, along_x: bool, line: float, mid: float, long: float, yaw: float, h: float, look: int, y0 := 0.0) -> void:
	var at: float = line + float(OUT[yaw]) * 0.08
	var x := mid if along_x else at
	var z := at if along_x else mid
	if has(kind):
		k.b(kind, x, z, yaw, {"loose": true, "look": look, "y": y0, "size": [snappedf(long / 3.0, 0.0001), snappedf(h / 3.0, 0.0001), 1.0]})
	else:
		var col: String = ["#b9b0a0", "#b9b0a0", "#8d9194", "#c9cfc9", "#b9b0a0", "#8d9194"][look]
		var hole: Vector2 = {"tn_opening": Vector2(long - 0.6, 2.4), "tn_hatch": Vector2(1.1, 1.4), "tn_vent": Vector2(0.55, 0.85)}.get(kind, Vector2.ZERO)
		var bits := [[0.0, y0 + h * 0.5, long, h]]
		if hole.x > 0.0:
			var s := (long - hole.x) * 0.5
			bits = [[-(hole.x + s) * 0.5, h * 0.5, s, h], [(hole.x + s) * 0.5, h * 0.5, s, h], [0.0, (hole.y + h) * 0.5, hole.x, h - hole.y]]
		for e: Array in bits:
			_block(x + (e[0] if along_x else 0.0), F + e[1], z + (0.0 if along_x else e[0]), e[2] if along_x else 0.15, e[3], 0.15 if along_x else e[2], col)
	if kind == "tn_wall" and y0 < 1.0:
		k.take(mid if along_x else line, line if along_x else mid, long if along_x else 0.34, 0.34 if along_x else long, 0.0, "a wall")


# Both sides of one.
func _both(along_x: bool, line: float, a: float, b: float, h0: float, look0: int, h1: float, look1: int, y0 := 0.0) -> void:   # 0: the south or east side, 1: the other
	_side(along_x, line, a, b, 0.0 if along_x else 90.0, h0, look0, y0)
	_side(along_x, line, a, b, 180.0 if along_x else 270.0, h1, look1, y0)


# Glass from a to b along its line (one piece, seen from both sides): panes between posts, on a low sill if `sill`.
func _glass(along_x: bool, line: float, a: float, b: float, h: float, y0 := 0.0, look := 0) -> void:
	var mid := (a + b) * 0.5
	var x := mid if along_x else line
	var z := line if along_x else mid
	if has("tn_glass"):
		k.b("tn_glass", x, z, 0.0 if along_x else 90.0, {"loose": true, "look": look, "y": y0, "size": [snappedf((b - a) / 3.0, 0.0001), snappedf(h / 3.0, 0.0001), 1.0]})
	else:
		k.pieces.append({"type": "block", "pos": k._at(x, F + y0 + 0.5, z), "size": [b - a if along_x else 0.1, 1.0, 0.1 if along_x else b - a], "color": "#9fc4c4"})
	if y0 < 1.0:
		k.take(x, z, b - a if along_x else 0.3, 0.3 if along_x else b - a, 0.0, "glass")


# A room's floor and ceiling, and its lamps: [every so many m, how far each shines, how bright, its cone].
func _room(x0: float, z0: float, x1: float, z1: float, h: float, floor_look: int, lamps := [3.6, 7.0, 1.5, 58.0], color := TUBE) -> void:
	var mid := Vector2(x0 + x1, z0 + z1) * 0.5
	var s := Vector2(x1 - x0, z1 - z0)
	if has("tn_floor"):
		k.b("tn_floor", mid.x, mid.y, 0, {"loose": true, "look": floor_look, "y": -F, "size": [snappedf(s.x / 3.0, 0.0001), 1.0, snappedf(s.y / 3.0, 0.0001)]})
	else:
		k.g("concrete", mid.x, mid.y, s.x, s.y, {"y": F - 0.1, "thick": 0.1, "color": ["#7d8084", "#b9b3a4", "#5e6266", "#c9c4b4"][floor_look]})
	if has("tn_ceiling"):
		k.b("tn_ceiling", mid.x, mid.y, 0, {"loose": true, "look": 0 if h < 5.0 else 1, "y": h, "size": [snappedf(s.x / 3.0, 0.0001), 1.0, snappedf(s.y / 3.0, 0.0001)]})
	else:
		_block(mid.x, F + h + 0.1, mid.y, s.x, 0.2, s.y, "#c8c6bd", {"top": true})
	if lamps.is_empty():
		return
	if has("tn_ceiling"):   # (a light under each lamp the ceiling piece draws, but for those that gave up)
		for l: Array in Room.lamps(s.x, s.y, 0 if h < 5.0 else 1):
			if l[2]:
				var from := Vector3(mid.x + l[0].x, F + h - 0.06 - float(l[1]), mid.y + l[0].y)
				_beam(from, Vector3(from.x, 0.0, from.z), color, lamps[3], lamps[1], lamps[2])
		return
	var nx := maxi(roundi(s.x / float(lamps[0])), 1)
	var nz := maxi(roundi(s.y / float(lamps[0])), 1)
	for i in nx:
		for j in nz:
			var at := Vector3(x0 + s.x * (i + 0.5) / nx, F + h - 0.15, z0 + s.y * (j + 0.5) / nz)
			_beam(at, Vector3(at.x, 0.0, at.z), color, lamps[3], lamps[1], lamps[2])


func _plan() -> void:
	# doorways
	for i in 3:
		_gap(true, LINE, ROOMS[i], 3.0 if i == 1 else 2.4)          # waiting room, front row
	_gap(false, -9.0, 14.6, 2.4)                                    # snack corner, entrance
	_gap(false, 9.0, 14.6, 2.4)                                     # entrance, complaints
	_gap(false, FILES[0], -18.6, 2.0)                               # cubicles, files
	_gap(false, FILES[1], -18.6, 2.0)                               # files, mail room
	_gap(false, FILES[1], -7.4, 1.1, "hatch")                       # ...and the big pigeonhole: both teams
	var line := (BACK + FRONT) * 0.5
	_gap(true, line, -23.0, 1.8)                                    # the staff doors
	_gap(true, line, 23.0, 1.8)
	# the front half: its rooms' outer walls (the windows are in _front_row and _waiting)
	var x := HALF.x
	var z := HALF.y
	_room(-x, FRONT - 0.45, -GLASS, LINE, LOW, 0)
	_room(-GLASS, FRONT - 0.45, GLASS, LINE, LOW, 0)
	_room(GLASS, FRONT - 0.45, x, LINE, LOW, 0)
	_room(-x, LINE, -9.0, z, LOW, 1)
	_room(-9.0, LINE, 9.0, z, LOW, 3)
	_room(9.0, LINE, x, z, LOW, 0)
	_room(-x, -z, FILES[0], BACK, HIGH, 2, [4.4, 9.5, 2.0, 60.0])
	_room(FILES[0], -z, FILES[1], -15.0, HIGH, 1, [4.4, 9.5, 1.6, 60.0])
	_room(FILES[1], -z, x, BACK, HIGH, 1, [4.4, 9.5, 2.0, 60.0])
	# between waiting rooms and front row, and in the front row
	_both(true, LINE, -x, x, LOW, TILE, LOW, STRIPE)
	_both(false, -9.0, LINE, z, LOW, PUTTY, LOW, TILE)
	_both(false, 9.0, LINE, z, LOW, PUTTY, LOW, PUTTY)
	# past the counter's ends
	for sg: float in [-1.0, 1.0]:
		var a := minf(sg * 21.0, sg * x)
		_both(true, line, a, a + 4.0, LOW, STRIPE, HIGH, GRAY)
	# over the counter, down to the top of its glass
	_side(true, BACK + 0.155, -21.0, 21.0, 180.0, HIGH - 2.7, OVER_GRAY, 2.7)
	_side(true, FRONT - 0.155, -21.0, 21.0, 0.0, LOW - 2.7, OVER, 2.7)
	# the back half
	for e: Array in [[true, -z, -x, x, 0.0], [false, -x, -z, BACK, 90.0], [false, x, -z, BACK, 270.0]]:
		_side(e[0], e[1], e[2], e[3], e[4], HIGH, GRAY)
	for i in 2:
		_both(false, FILES[i], -z, -15.0, HIGH, GRAY, HIGH, GRAY)
		_both(false, FILES[i], -15.0, BACK, DECK - 0.15, GRAY, DECK - 0.15, GRAY)
	k.starts(Vector2(0.0, 16.6), Vector2(18.6, -14.6))


# --- the counter

const FLAPS := [-12.6, 12.6]                         # both teams
const SLOTS := [-19.2, -9.6, -4.6, 5.4, 19.2]        # demons only

func _counter() -> void:
	var line := (BACK + FRONT) * 0.5
	var marks := []                                  # [x, how wide the piece is, its look: 0 plain, 1 a clerk's window, 2 the flap, 3 a slot]
	for x: float in FLAPS:
		marks.append([x, 2.0, 2])
	for x: float in SLOTS:
		marks.append([x, 1.2, 3])
	for x: float in [-16.65, -15.0, 0.0, 15.0, 16.65, -2.0, 2.0]:
		if absf(x) != 15.0:
			marks.append([x, 1.8 if x != 0.0 else 2.0, 1])
	marks.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var at := -21.0
	for e: Array in marks + [[21.0, 0.0, -1]]:
		var a: float = float(e[0]) - float(e[1]) * 0.5
		if a - at > 0.02:
			_run(at, a, 0, line)
		elif a < at - 0.02:
			k.said.append("the counter's parts at %.1f run into each other" % e[0])
		if e[2] >= 0:
			_run(a, a + float(e[1]), e[2], line)
		at = a + float(e[1])


func _run(a: float, b: float, look: int, line: float) -> void:
	var mid := (a + b) * 0.5
	if has("tn_counter"):
		k.b("tn_counter", mid, line, 0, {"loose": true, "look": look, "size": [snappedf((b - a) / 3.0, 0.0001), 1.0, 1.0]})
	else:
		var hole: Vector2 = [Vector2.ZERO, Vector2.ZERO, Vector2(1.1, 1.4), Vector2(0.55, 0.85)][look]
		var s := (b - a - hole.x) * 0.5
		for e: Array in ([[mid, 0.55, b - a, 1.1]] if hole.x == 0.0 else [[a + s * 0.5, 0.55, s, 1.1], [b - s * 0.5, 0.55, s, 1.1]]):
			_block(e[0], F + e[1], line, e[2], e[3], 0.9, "#8a7a66")
		if look == 3:
			_block(mid, F + 0.975, line, 0.55, 0.25, 0.9, "#8a7a66")
	k.take(mid, line, b - a, 0.9, 0.0, "the counter")


# --- the waiting rooms: the same room three times
# What is bolted down is the same three times over: walls, tables, painting, tubs, counter. What is loose is a mess of the same few things, and it
# is dealt anew each round over all three rooms ("deal" 1, map_deal.gd): tried with a stand-in angel, a tidy room gave a copy away in seconds.

const DEAL := 1

# Where loose things lie in one room, from its middle: [x, z, yaw, stray]. The door is at (0, 9), the counter at z -4; the way between is clear.
func _spots(room: int) -> Array:
	var out := []
	for sg: float in [-1.0, 1.0]:
		for i in 5:                                                 # an island of seats, back to back
			var x := sg * (2.75 + 0.95 * i)
			out.append([x, 1.05, 180, 0.1])
			out.append([x, 2.1, 0, 0.1])
		for i in 6:                                                 # a ring about the low table
			var a := TAU * (i + 0.5) / 6.0
			out.append([sg * 4.7 + sin(a) * 1.75, 5.2 + cos(a) * 1.35, rad_to_deg(a) + 180.0, 0.22])
		for i in 5:                                                 # and a row under the wall
			out.append([sg * (2.75 + 1.0 * i), 8.3, 180, 0.1])
	# the strays: pushed aside, carried off, left where somebody gave up
	out.append_array([[[-7.3, 3.7, 80, 0.3], [7.2, 3.6, 250, 0.3], [-1.9, 3.7, 40, 0.3], [2.1, -0.9, 200, 0.3], [-6.4, -1.0, 130, 0.3], [6.6, -2.4, 320, 0.3]],
			[[-7.2, -0.6, 100, 0.3], [6.9, -0.7, 240, 0.3], [2.0, 3.6, 310, 0.3], [-2.3, -1.3, 170, 0.3], [-6.6, -2.7, 30, 0.3], [7.4, 3.5, 200, 0.3]],
			[[7.3, 3.8, 280, 0.3], [-7.3, 3.4, 60, 0.3], [1.9, 3.8, 330, 0.3], [-1.9, -1.2, 150, 0.3], [6.2, -1.2, 230, 0.3], [-6.8, -2.5, 20, 0.3]]][room])
	return out


# What lies there: so many of each, over the three rooms together (whatever is left over is chairs).
func _mess() -> Array:
	return [["file_box" if k.PropLib.TYPES.has("file_box") else "med_bucket", 20], ["trash_can", 12],
			["office_plant" if k.PropLib.TYPES.has("office_plant") else "flower_pot_geraniums", 14], ["fire_extinguisher", 6]]


func _waiting() -> void:
	for sg: float in [-1.0, 1.0]:
		_glass(false, sg * GLASS, -1.4, 6.4, LOW)
		_windows(false, sg * HALF.x, FRONT, LINE, -sg)
	var spots := []
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			k.m("furniture/table_low", ROOMS[i] + sg * 4.7, 5.2, 0, {"loose": true})
			k.take(ROOMS[i] + sg * 4.7, 5.2, 1.8, 1.1, 0.0, "a low table")
		for e: Array in _spots(i):
			spots.append([ROOMS[i] + float(e[0]), e[1], e[2], e[3]])
	_deal(spots, _mess(), chair, DEAL)


# Puts `mess` ([[prop, how many], ...]) and otherwise `rest` on these spots, one group that is dealt anew each round. Every spot takes every kind.
func _deal(spots: Array, mess: Array, rest: String, group: int, y := 0.0) -> void:
	var ids := []
	for e: Array in mess:
		for i in int(e[1]):
			ids.append(e[0])
	while ids.size() < spots.size():
		ids.append(rest)
	for i in range(ids.size() - 1, 0, -1):
		var j: int = k.rng.randi_range(0, i)
		var t: String = ids[i]
		ids[i] = ids[j]
		ids[j] = t
	for i in spots.size():
		var s: Array = spots[i]
		for j in i:
			var o: Array = spots[j]
			if Vector2(float(s[0]) - float(o[0]), float(s[1]) - float(o[1])).length() < 0.62 + float(s[3]) + float(o[3]):
				k.said.append("spots %.1f, %.1f and %.1f, %.1f of deal %d are too close" % [s[0], s[1], o[0], o[1], group])
		var near: Array = k.taken.filter(func(q: Array) -> bool: return q[3] in ["a wall", "glass", "the counter", "a low table", "a doorway", "a hatch", "the stair"] and k._off(q, Vector2(s[0], s[1])) < 0.33 + float(s[3]) - (0.2 if q[3] == "a wall" else 0.0))
		if not near.is_empty():
			k.said.append("spot %.1f, %.1f of deal %d is too close to %s" % [s[0], s[1], group, near[0][3]])
		P(ids[i], s[0], s[1], fposmod(s[2], 360.0), y, {"deal": group, "stray": s[3]})


# An outer wall of windows: from a to b, looking in the way `inward` points.
func _windows(along_x: bool, line: float, a: float, b: float, inward: float) -> void:
	var yaw := (0.0 if inward > 0.0 else 180.0) if along_x else (90.0 if inward > 0.0 else 270.0)
	_wall("tn_window" if has("tn_window") else "tn_wall", along_x, line, (a + b) * 0.5, b - a, yaw, LOW, STRIPE)


func _front_row() -> void:
	_windows(true, HALF.y, -HALF.x, -9.0, -1.0)
	_windows(true, HALF.y, 9.0, HALF.x, -1.0)
	_windows(false, -HALF.x, LINE, HALF.y, 1.0)
	_windows(false, HALF.x, LINE, HALF.y, -1.0)
	_side(true, HALF.y, -9.0, 9.0, 180.0, LOW, PUTTY)


# --- behind the counter

func _back() -> void:
	# Management: its floor over the files, with the duct under it (z -12.95 to -12.25) and the hole up out of it at x 1
	var x0: float = FILES[0]
	var x1: float = FILES[1]
	for e: Array in [[x0, x1, -15.0, -12.95], [x0, x1, -12.25, BACK], [x0, 0.7, -12.95, -12.25], [1.3, x1, -12.95, -12.25]]:
		if has("tn_deck"):
			k.b("tn_deck", (e[0] + e[1]) * 0.5, (e[2] + e[3]) * 0.5, 0, {"loose": true, "y": DECK - 0.15, "size": [snappedf((e[1] - e[0]) / 3.0, 0.0001), 1.0, snappedf((e[3] - e[2]) / 3.0, 0.0001)]})
			continue
		_block((e[0] + e[1]) * 0.5, F + DECK - 0.075, (e[2] + e[3]) * 0.5, e[1] - e[0], 0.15, e[3] - e[2], "#6e7276")
	_stairs()


func _stairs() -> void:
	for sg: float in [-1.0, 1.0]:
		var x: float = (FILES[0] if sg < 0.0 else FILES[1]) + sg * 0.95
		k.take(x, -12.9, 1.7, 7.6, 0.0, "the stair")
		if has("tn_stair"):   # (its rail on the side away from the files' wall)
			k.b("tn_stair", x, -12.775, 0, {"loose": true, "look": 0 if sg < 0.0 else 1})
			continue
		var n := 16
		for i in n:
			_block(x, F + DECK * (i + 0.5) / n, -16.4 + 5.6 * (i + 0.5) / n, 1.5, DECK / n + 0.02, 5.6 / n + 0.1, "#55595c")
		_block(x, F + DECK - 0.1, -10.0, 1.5, 0.2, 1.7, "#55595c")


func _clutter() -> void:
	pass
