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
const DUCT_Z := -12.6
const DUCT_Y := 2.27             # its underside; its floor is 3 cm up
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
	k = load("res://tools/new_maps/kit.gd").new("Take a Number", 25.8, 8, {"time": "day", "weather": "clear", "backdrop": "hellscape", "mood": "office_hours",
			"ceiling": 12, "ground_color": "#3a2a26", "wall_color": "#4a3a34"})
	k.floors = func(_x: float, _z: float) -> float: return F
	if k.PropLib.TYPES.has("waiting_chair"):
		chair = "waiting_chair"
	_plan()
	_counter()
	_waiting()
	_front_row()
	_glow()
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
	if long > 18.0:   # (a map cuts a piece off at ten times its size, 30 m, without a word)
		_wall(kind, along_x, line, mid - long * 0.25, long * 0.5, yaw, h, look, y0)
		_wall(kind, along_x, line, mid + long * 0.25, long * 0.5, yaw, h, look, y0)
		return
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
func _room(x0: float, z0: float, x1: float, z1: float, h: float, floor_look: int, lamps := [3.6, 7.0, 1.5, 58.0], color := TUBE, let_in := false) -> void:   # (floor_look -1: no floor)
	var mid := Vector2(x0 + x1, z0 + z1) * 0.5
	var s := Vector2(x1 - x0, z1 - z0)
	var style := 0 if let_in or h < 5.0 else 1
	if floor_look < 0:
		pass
	elif has("tn_floor"):
		k.b("tn_floor", mid.x, mid.y, 0, {"loose": true, "look": floor_look, "y": -F, "size": [snappedf(s.x / 3.0, 0.0001), 1.0, snappedf(s.y / 3.0, 0.0001)]})
	else:
		k.g("concrete", mid.x, mid.y, s.x, s.y, {"y": F - 0.1, "thick": 0.1, "color": ["#7d8084", "#b9b3a4", "#5e6266", "#c9c4b4"][floor_look]})
	if has("tn_ceiling"):
		k.b("tn_ceiling", mid.x, mid.y, 0, {"loose": true, "look": style, "y": h, "size": [snappedf(s.x / 3.0, 0.0001), 1.0, snappedf(s.y / 3.0, 0.0001)]})
	else:
		_block(mid.x, F + h + 0.1, mid.y, s.x, 0.2, s.y, "#c8c6bd", {"top": true})
	if lamps.is_empty():
		return
	if has("tn_ceiling"):   # (a light under each lamp the ceiling piece draws, but for those that gave up)
		for l: Array in Room.lamps(s.x, s.y, style):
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
	# the files under Management: a floor, and lamps by themselves under its deck
	k.b("tn_floor", 0.5, (BACK - 15.0) * 0.5, 0, {"loose": true, "look": 1, "y": -F, "size": [5.0, 1.0, snappedf((15.0 + BACK) / 3.0, 0.0001)]})
	for e: Array in [[-4.0, -14.55], [0.9, -14.3], [5.0, -14.55], [-4.6, -10.0], [0.9, -9.9], [5.4, -10.0], [-4.0, -6.5], [0.9, -6.5], [5.0, -6.5]]:
		k.b("tn_ceiling", e[0], e[1], 0, {"loose": true, "y": DECK - 0.35, "size": [0.4, 1.0, 0.4]})
		var l: Array = Room.lamps(1.2, 1.2, 0)[0]
		var from := Vector3(e[0] + l[0].x, F + DECK - 0.42, e[1] + l[0].y)
		_beam(from, Vector3(from.x, 0.0, from.z), TUBE, 66.0, 4.6, 1.5)
	# between waiting rooms and front row, and in the front row
	_both(true, LINE, -x, x, LOW, TILE, LOW, STRIPE)
	_both(false, -9.0, LINE, z, LOW, PUTTY, LOW, TILE)
	_both(false, 9.0, LINE, z, LOW, PUTTY, LOW, PUTTY)
	# past the counter's ends
	for sg: float in [-1.0, 1.0]:
		var a := minf(sg * 21.0, sg * x)
		_both(true, line, a, a + 4.0, LOW, STRIPE, HIGH, GRAY)
		_wall("tn_wall", false, sg * x, (line + FRONT) * 0.5, FRONT - line, 90.0 if sg < 0.0 else 270.0, LOW, STRIPE)      # (the windows begin at FRONT)
	# over the counter, down to the top of its glass
	_side(true, BACK + 0.155, -21.0, 21.0, 180.0, HIGH - 2.7, OVER_GRAY, 2.7)
	_side(true, FRONT - 0.155, -21.0, 21.0, 0.0, LOW - 2.7, OVER, 2.7)
	# the back half
	for e: Array in [[true, -z, -x, x, 0.0], [false, -x, -z, line, 90.0], [false, x, -z, line, 270.0]]:
		_side(e[0], e[1], e[2], e[3], e[4], HIGH if e[0] else HIGH - 0.002, GRAY)      # (where two walls meet, their tops not in one plane: they would flicker)
	for i in 2:
		_both(false, FILES[i], -z, -15.0, HIGH, GRAY, HIGH, GRAY)
		_both(false, FILES[i], -15.0, DUCT_Z - 0.38, DECK - 0.15, GRAY, DECK - 0.15, GRAY)
		_both(false, FILES[i], DUCT_Z - 0.38, DUCT_Z + 0.38, DUCT_Y, GRAY, DUCT_Y, GRAY)      # (the duct goes through over it)
		_both(false, FILES[i], DUCT_Z + 0.38, BACK, DECK - 0.15, GRAY, DECK - 0.15, GRAY)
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
			marks.append([x, 1.8 if absf(x) > 2.0 else 2.0, 1])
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
			if room == 2 and sg > 0.0 and i == 0:                   # (it stood in the way to the EXIT)
				out.append([-7.2, -0.2, 70, 0.22])
				continue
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
		if sg < 0.0:
			_windows(false, -HALF.x, FRONT, LINE, 1.0)
	_windows(false, HALF.x, FRONT, 4.2, -1.0)      # (the EXIT stands in the wall past them)
	_wall("tn_wall", false, HALF.x, 6.6, 4.8, 270.0, LOW, STRIPE)
	var spots := []
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			k.b("tn_desk", ROOMS[i] + sg * 4.7, 5.2, 0, {"loose": true, "look": 3, "size": [1.1, 1.0, 1.3]})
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
	_wall("tn_window" if has("tn_window") else "tn_wall", along_x, line, (a + b) * 0.5, b - a, yaw, LOW if along_x else LOW + 0.003, STRIPE, 0.0 if along_x else -0.003)      # (two sills meet in a corner)


func _front_row() -> void:
	_windows(true, HALF.y, -HALF.x, -9.0, -1.0)
	_windows(true, HALF.y, 9.0, HALF.x, -1.0)
	_windows(false, -HALF.x, LINE, HALF.y, 1.0)
	_windows(false, HALF.x, LINE, HALF.y, -1.0)
	_side(true, HALF.y, -9.0, 9.0, 180.0, LOW, PUTTY)


# The glow of the lava, in at every window: low, orange, and it ends on the floor a few meters in.
func _glow() -> void:
	for z: float in [-2.0, 2.0, 11.0, 15.0, 19.0]:
		for sg: float in [-1.0, 1.0]:
			_beam(Vector3(sg * 24.7, 2.9, z), Vector3(sg * 20.6, 0.0, z), LAVA, 52.0, 6.5, 1.6)
	for x: float in [-22.0, -17.0, -12.0, 12.0, 17.0, 22.0]:
		_beam(Vector3(x, 2.9, 20.7), Vector3(x, 0.0, 16.6), LAVA, 52.0, 6.5, 1.6)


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
	_management()


# Upstairs: a ceiling of its own, glass on three sides, a doorway from each stair's landing, and the duct under its floor.
func _management() -> void:
	var x0: float = FILES[0]
	var x1: float = FILES[1]
	_room(x0, -15.0, x1, BACK, HIGH - 0.02, -1, [3.6, 5.5, 1.3, 58.0], TUBE, true)
	_glass(true, -14.995, x0, x1, HIGH - DECK - 0.04, DECK, 1)      # (just before the ends of the walls under it)
	for x: float in FILES:
		_glass(false, x, -15.0, -10.62, HIGH - DECK - 0.04, DECK, 1)
		_glass(false, x, -9.28, BACK, HIGH - DECK - 0.04, DECK, 1)
		_glass(false, x, -10.62, -9.28, HIGH - DECK - 2.44, DECK + 2.4, 1)      # over the doorway
		var out := -1.0 if x < 0.0 else 1.0
		k.b("tn_deck", x + out * 0.1, -9.975, 0, {"loose": true, "y": DECK - 0.152, "size": [0.0667, 1.0, 0.548]})      # between the landing and the floor, a hair under both
		k.b("tn_glass", x + out * 0.95, -9.15, 0, {"loose": true, "look": 2, "y": DECK, "size": [0.5, 0.3667, 1.0]})      # the landing's open end
		S(6, x + out * 0.09, DECK + 2.58, -9.95, 270.0 if x < 0.0 else 90.0)
	# the duct, from one stair to the other: a grille that hangs open over the files, a hole up through the floor
	for e: Array in [[x0 - 0.16, -3.4, 0], [-3.4, -2.6, 1], [-2.6, 0.6, 0], [0.6, 1.4, 2], [1.4, x1 + 0.16, 0]]:
		k.b("tn_duct", (e[0] + e[1]) * 0.5, DUCT_Z, 0, {"loose": true, "look": e[2], "y": DUCT_Y, "size": [snappedf((e[1] - e[0]) / 3.0, 0.0001), 1.0, 1.0]})


# --- the furniture

# A sign, a poster or the painting: its middle at y over the floor.
func S(look: int, x: float, y: float, z: float, yaw: float, more := {}) -> void:
	var q := {"loose": true, "look": look, "y": y}
	q.merge(more, true)
	k.b("tn_sign", x, z, yaw, q)


# A piece of furniture that speaks for its floor (and complains when it stands in something but the wall behind it: a wall speaks for more than it is).
func T(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	var q := {"pad": -0.015}
	q.merge(more, true)
	var walls: Array = k.taken.filter(func(t: Array) -> bool: return t[3] == "a wall")
	k.taken = k.taken.filter(func(t: Array) -> bool: return t[3] != "a wall")
	k.b(kind, x, z, yaw, q)
	k.taken.append_array(walls)


# Things on a desk (tn_small), `along` its front and `deep` from its middle.
func D(look: int, desk: Array, along: float, deep := 0.0, turn := 0.0) -> void:
	var a := deg_to_rad(float(desk[2]))
	var at := Vector2(desk[0], desk[1]) + Vector2(cos(a), -sin(a)) * along + Vector2(sin(a), cos(a)) * deep
	k.b("tn_small", at.x, at.y, fposmod(float(desk[2]) + 180.0 + turn, 360.0), {"loose": true, "look": look, "y": 0.75 + (float(desk[3]) if desk.size() > 3 else 0.0)})


# A cubicle's wall from a to b.
func _panel(a: Vector2, b: Vector2, look := 0) -> void:
	var d := b - a
	k.b("tn_cubicle", (a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.0 if absf(d.x) > absf(d.y) else 90.0, {"loose": true, "look": look, "size": [snappedf(d.length() / 1.6, 0.0001), 1.0, 1.0]})
	k.take((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, maxf(absf(d.x), 0.1), maxf(absf(d.y), 0.1), 0.0, "a wall")


func _shelf(x: float, z: float, yaw: float, w: float, h: float) -> void:
	T("tn_shelf", x, z, yaw, {"size": [snappedf(w / 3.0, 0.0001), snappedf(h / 5.4, 0.0001), 1.0]})


func _clutter() -> void:
	_signs()
	_entrance()
	_snacks()
	_complaints()
	_cubicles()
	_files()
	_mail()
	_boss()


func _signs() -> void:
	# the numbers: one large board over the middle of the counter, smaller ones over its ends, two for the clerks. Link 1: the button of the ticket machine
	k.b("tn_board", 0.0, FRONT + 0.11, 0, {"loose": true, "y": 2.8, "power": 1})
	# link 2: the intercom, on the counter's front and on the manager's wall. Every loudspeaker asks everybody to remain seated
	k.b("power_button_modern", 0.8, FRONT + 0.012, 0, {"loose": true, "y": 0.72, "power": 2})
	k.b("power_button_modern", 1.7, BACK, 180, {"loose": true, "y": DECK + 1.1, "power": 2})
	for i: int in [0, 2]:
		k.b("tn_board", ROOMS[i], FRONT + 0.07, 0, {"loose": true, "y": 3.05, "power": 1, "size": [0.62, 0.62, 0.62]})
		k.b("tn_board", [-16.0, 0.0, 16.5][i], BACK - 0.11, 180, {"loose": true, "y": 3.4, "power": 1})
	for i in 3:
		var x: float = ROOMS[i]
		for sg: float in [-1.0, 1.0]:
			S(5, x + sg * 5.6, 3.3, FRONT + 0.02, 0)
			S(1, x + sg * 4.9, 2.2, LINE - 0.18, 180)
			k.b("tn_plant", x + sg * 1.9, 8.4, 40.0 + 70.0 * sg, {"loose": true})
		S(0, x - 3.2, 1.95, LINE - 0.18, 180)
		S(4, x + 3.2, 1.95, LINE - 0.18, 180)
		k.b("tn_floor", x, (LINE + FRONT) * 0.5, 0, {"loose": true, "look": 4, "y": -F, "size": [0.7333, 1.0, snappedf((LINE - FRONT - 0.3) / 3.0, 0.0001)]})
		k.b("tn_speaker", x + 0.0, LINE - 0.255, 180, {"loose": true, "y": 3.45, "power": 2})
		S(2, x, 2.95 if i != 1 else 3.7, LINE + 0.9, 0)
	S(9, -8.0, 2.95, 14.6, 90)
	S(3, 8.0, 2.95, 14.6, 90)


func _entrance() -> void:
	T("tn_lift", 0.0, HALF.y - 0.155 - 0.07, 180)
	T("tn_ticket", 2.6, 10.0, 0, {"power": 1})
	k.b("power_button_modern", 3.3, LINE + 0.2, 0, {"loose": true, "y": 1.1, "power": 1})
	S(10, 2.6, 2.95, 10.0, 0)
	S(0, 5.2, 1.95, LINE + 0.18, 0)
	S(4, -3.2, 1.95, LINE + 0.18, 0)
	S(1, -5.4, 2.2, LINE + 0.18, 0)
	for sg: float in [-1.0, 1.0]:
		T("tn_plant", sg * 2.2, 20.1, 30.0 * sg)
		S(1, sg * 5.2, 2.2, HALF.y - 0.18, 180)
	k.b("tn_speaker", -3.2, LINE + 0.255, 0, {"loose": true, "y": 3.45, "power": 2})
	# a short bit of rope for a queue nobody stands in
	for z: float in [11.4, 12.6]:
		T("queue_rope", 5.4, z, 0, {"size": [1.5, 1.0, 1.0]})
	# where the EXIT comes out
	k.b("tn_exit", -9.0 + 0.155 + 0.12, 18.0, 90, {"loose": true})
	k.take(-8.2, 18.0, 1.8, 2.6, 0.0, "the way out")
	k.pieces.append({"type": "portal", "pos": k._at(-9.0 + 0.30, F + 1.15, 18.0), "rot": [0, 90, 0], "radius": 1.05, "color": "#39c46a", "channel": 1, "way": 2})
	k.b("tn_exit", HALF.x - 0.155 - 0.12, 6.0, 270, {"loose": true})
	k.take(24.2, 6.0, 1.6, 2.6, 0.0, "the EXIT")
	k.pieces.append({"type": "portal", "pos": k._at(HALF.x - 0.30, F + 1.15, 6.0), "rot": [0, 270, 0], "radius": 1.05, "color": "#39c46a", "channel": 1, "way": 1})
	_deal([[-7.9, 10.0, 120, 0.12], [-6.7, 10.0, 0, 0.12], [-5.6, 10.0, 0, 0.12], [-4.5, 10.0, 0, 0.12], [-3.3, 10.1, 0, 0.12],
			[-7.6, 11.6, 90, 0.2], [-5.6, 20.2, 180, 0.1], [-4.6, 20.2, 180, 0.1], [-6.7, 20.2, 180, 0.1], [4.0, 20.2, 180, 0.1], [5.0, 20.2, 180, 0.1], [6.0, 20.2, 180, 0.1], [7.1, 20.2, 180, 0.1],
			[8.1, 18.8, 270, 0.12], [8.1, 17.6, 270, 0.12], [8.1, 11.4, 270, 0.12], [7.9, 10.1, 300, 0.12]],
			[["office_plant", 3], ["trash_can", 2], ["file_box", 3], ["fire_extinguisher", 1], ["water_cooler", 1]], chair, 4)


func _snacks() -> void:
	for i in 3:
		T("tn_snack", -23.9 + 1.12 * i, 9.6, 0)
	P("restaurant/fridge_A", -24.2, 19.7, 90)
	for e: Array in [[-13.6, 20.35], [-12.0, 20.35], [-10.4, 20.35]]:   # the kitchenette: desks nobody sits at, their backs to the window
		T("tn_desk", e[0], e[1], 0)
	for e: Array in [[1, -13.9, 20.3], [5, -12.2, 20.3], [1, -11.7, 20.4], [5, -10.1, 20.35], [7, -13.2, 20.3]]:
		k.b("tn_small", e[1], e[2], 180.0, {"loose": true, "look": e[0], "y": 0.75})
	P("restaurant/jar_A_small", -11.0, 20.3, 180, 0.76)
	S(0, -13.2, 1.95, LINE + 0.18, 0)
	S(1, -11.0, 2.2, LINE + 0.18, 0)
	S(4, -9.0 - 0.18, 1.95, 11.4, 270)
	k.b("tn_speaker", -9.255, 17.6, 270, {"loose": true, "y": 3.45, "power": 2})
	T("tn_plant", -24.1, 12.2, 10)
	T("tn_plant", -9.9, 9.95, 200)
	var spots := []
	for e: Array in [[-21.0, 14.2, 0.2], [-16.7, 16.6, 0.9], [-20.8, 18.4, 0.5], [-12.6, 13.0, 1.3], [-12.4, 17.4, 0.0]]:      # small round tables, and what stands about them
		P("restaurant/table_round_A_small", e[0], e[1], 0)
		for i in 3:
			var a: float = float(e[2]) + TAU * i / 3.0
			spots.append([float(e[0]) + sin(a) * 1.12, float(e[1]) + cos(a) * 1.12, rad_to_deg(a) + 180.0, 0.08])
	spots.append_array([[-24.0, 14.6, 90, 0.15], [-24.0, 15.9, 90, 0.15], [-24.1, 17.4, 90, 0.12], [-19.9, 9.95, 0, 0.12], [-18.7, 9.95, 0, 0.1], [-16.6, 20.1, 180, 0.12], [-17.9, 20.2, 180, 0.12], [-14.3, 10.0, 0, 0.12]])
	_deal(spots, [["trash_can", 4], ["office_plant", 2], ["water_cooler", 3], ["file_box", 3], ["fire_extinguisher", 1]], chair, 4)


func _complaints() -> void:
	T("tn_complaints", 20.9, LINE + 0.155 + 0.25, 0)
	for z: float in [11.7, 12.9, 14.1]:                             # a silly long rope for it
		T("queue_rope", 20.4 + (0.6 if z == 12.9 else -0.6), z, 0, {"size": [3.0, 1.0, 1.0]})
	S(3, 20.9, 2.95, 10.4, 0)
	S(0, 18.4, 1.95, LINE + 0.18, 0)
	S(4, 23.4, 1.95, LINE + 0.18, 0)
	S(1, 11.6, 2.2, LINE + 0.18, 0)
	S(5, 9.18, 2.4, 18.0, 90)
	k.b("tn_speaker", 9.255, 11.4, 90, {"loose": true, "y": 3.45, "power": 2})
	T("tn_plant", 24.2, 10.0, 100)
	T("tn_plant", 10.0, 9.95, 10)
	for i in 3:                                                     # tables to fill in forms at
		var desk := [12.2 + 3.0 * i, 17.4, 0.0]
		T("tn_desk", desk[0], desk[1], desk[2])
		D(4, desk, -0.45, 0.05, 10.0)
		D([6, 2, 4][i], desk, 0.05, 0.0, -8.0)
		if i != 1:
			P("furniture/book_set", float(desk[0]) + 0.5, 17.4, 5, 0.76)
	_deal([[12.2, 16.5, 0, 0.12], [15.2, 16.5, 0, 0.12], [18.2, 16.5, 0, 0.12], [10.2, 19.9, 180, 0.12], [11.4, 20.1, 180, 0.12], [12.6, 20.1, 180, 0.12], [13.8, 20.1, 180, 0.12], [15.0, 20.1, 180, 0.12], [16.2, 20.1, 180, 0.12],
			[17.4, 20.1, 180, 0.12], [20.4, 20.1, 180, 0.12], [21.6, 20.1, 180, 0.12], [22.8, 20.1, 180, 0.12], [24.1, 20.0, 200, 0.12], [24.1, 18.7, 270, 0.12], [24.1, 17.4, 270, 0.12], [24.1, 16.1, 270, 0.12],
			[21.0, 17.2, 300, 0.3], [22.4, 16.0, 40, 0.25], [13.6, 14.2, 200, 0.3], [13.0, 11.6, 80, 0.3], [12.6, 10.0, 0, 0.12], [13.8, 10.0, 0, 0.12], [14.6, 12.8, 20, 0.3]],
			[["file_box", 9], ["trash_can", 3], ["office_plant", 3], ["water_cooler", 1], ["fire_extinguisher", 1]], chair, 4)


# --- behind the counter

func _cubicles() -> void:
	var desks := []
	var spots := []
	for i in 4:                                                     # along the west wall, open to the east
		var z := -18.6 + 2.45 * i
		if i > 0:
			_panel(Vector2(-24.84, z - 1.225), Vector2(-22.6, z - 1.225), i % 2)
		desks.append([-24.4, z, 270.0])
		spots.append([-23.45, z, 270, 0.12])
	_panel(Vector2(-24.84, -19.825), Vector2(-22.6, -19.825), 1)
	_panel(Vector2(-24.84, -10.025), Vector2(-22.6, -10.025), 0)
	for i in 4:                                                     # under the north wall, open to the south
		var x := -18.4 + 2.4 * i
		_panel(Vector2(x - 1.2, -20.84), Vector2(x - 1.2, -18.7), i % 2)
		desks.append([x, -20.4, 180.0])
		spots.append([x, -19.45, 180, 0.12])
	_panel(Vector2(-10.0, -20.84), Vector2(-10.0, -18.7), 1)
	for row: Array in [[-15.0, -16.9, 1.0], [-9.4, -7.4, -1.0]]:    # either side of the shrine, their backs to it; two of three leave a gap a demon fits through
		var back: float = row[0]
		var open: float = row[1]
		for i in 3:
			var x := -20.0 + 2.4 * i
			_panel(Vector2(x, back), Vector2(x, open), i % 2)
			var slim := i != 1
			_panel(Vector2(x + 0.035, back), Vector2(x + (1.80 if slim else 2.365), back), (i + 1) % 2)
			desks.append([x + (0.88 if slim else 1.2), back - float(row[2]) * 0.44, 0.0 if row[2] > 0.0 else 180.0])
			spots.append([x + (0.95 if slim else 1.2), back - float(row[2]) * 1.38, 0 if row[2] > 0.0 else 180, 0.1])
		_panel(Vector2(-12.8, back), Vector2(-12.8, open), 1)
	for i in desks.size():
		var d: Array = desks[i]
		T("tn_desk", d[0], d[1], d[2], {"look": 1 if i % 5 != 3 else 0})
		D([0, 2, 0, 4, 0][i % 5], d, 0.38, 0.0, 12.0)
		if i % 3 == 0:
			D([5, 1, 3, 6, 1][i / 3], d, 0.62, -0.2, 40.0)
		if i % 5 == 3:
			P(["printer_hp", "furniture/pictureframe_standing_B", "printer_hp"][i / 5], d[0], d[1], fposmod(float(d[2]) + 180.0, 360.0), 0.76)
	# what stands in the aisles
	spots.append_array([[-21.6, -20.2, 180, 0.12], [-20.6, -20.2, 180, 0.12], [-8.2, -20.32, 200, 0.05], [-9.3, -20.2, 180, 0.12], [-21.2, -13.6, 90, 0.35], [-21.4, -11.2, 60, 0.3], [-24.2, -9.2, 90, 0.12],
			[-24.2, -8.0, 90, 0.12], [-24.2, -6.8, 90, 0.12], [-19.4, -5.7, 0, 0.12], [-16.9, -5.8, 0, 0.2], [-14.6, -5.7, 0, 0.12], [-10.6, -5.8, 0, 0.2], [-9.3, -5.7, 0, 0.12], [-8.2, -7.6, 270, 0.15],
			[-11.4, -8.6, 300, 0.3], [-10.6, -11.6, 270, 0.3], [-11.5, -13.4, 200, 0.3], [-10.8, -15.6, 250, 0.3], [-8.0, -6.3, 270, 0.12]])
	_deal(spots, [["office_chair", 15], ["file_box", 9], ["trash_can", 4], ["water_cooler", 2], ["fire_extinguisher", 1]], "office_plant", 2)
	S(1, -24.82, 2.6, -8.0, 90)
	S(0, -21.1, 2.4, -20.82, 0)
	# the tall bare walls: what management hangs up to cheer everybody on, and the employee of the eon, once for each eon
	for e: Array in [[11, -24.80, -17.6, 90], [12, -24.80, -12.4, 90], [13, -17.2, -20.80, 0]]:
		S(e[0], e[1], 3.7, e[2], e[3], {"size": [1.7, 1.7, 1.5]})
	for i in 5:
		S(14, -12.6 + 0.82 * i, 2.5, -20.82, 0)
	k.b("tn_speaker", -7.255, -20.0, 270, {"loose": true, "y": 4.2, "power": 2})


func _files() -> void:
	for i in 5:                                                     # up to the ceiling
		_shelf(-5.3 + 2.9 * i, -20.51, 0, 2.88, 5.9)
	for x: float in [-3.1, 4.1]:
		_shelf(x, -16.4, 0, 4.8, 2.9)
	for z: float in [-13.4, -11.0, -8.9]:                           # under Management
		_shelf(-2.6, z, 0 if z < -12.0 else 180, 5.4, 2.7)
		_shelf(4.0, z, 0 if z < -12.0 else 180, 4.4, 2.7)
	S(8, -7.18, 2.75, -18.6, 270)
	S(8, 8.18, 2.75, -18.6, 90)
	S(7, 7.82, 2.75, -18.6, 270)
	_deal([[-4.0, -19.5, 0, 0.15], [-1.4, -19.5, 0, 0.15], [0.6, -17.6, 40, 0.3], [2.6, -19.5, 0, 0.15], [5.2, -19.5, 0, 0.15], [0.5, -15.9, 90, 0.3],
			[-6.2, -15.2, 90, 0.12], [-3.6, -14.7, 0, 0.3], [-0.6, -14.9, 0, 0.3], [2.9, -14.8, 0, 0.3], [5.6, -14.8, 0, 0.3], [-5.0, -12.2, 0, 0.12], [-0.6, -12.2, 0, 0.12], [3.6, -12.2, 0, 0.12],
			[1.0, -10.0, 0, 0.12], [-4.4, -9.95, 0, 0.08], [5.0, -9.95, 0, 0.08], [-5.6, -7.4, 90, 0.3], [-3.0, -6.0, 180, 0.3], [-0.6, -7.2, 180, 0.3], [1.2, -5.8, 180, 0.2], [3.2, -7.1, 180, 0.3], [5.2, -5.9, 180, 0.2]],
			[["office_chair", 5], ["city/box_B", 6], ["trash_can", 2], ["fire_extinguisher", 1]], "file_box", 3)


func _mail() -> void:
	for i in 3:
		T("tn_pigeon", 11.4 + 2.42 * i, -20.61, 0)
	for i in 2:                                                     # an island of them, back to back
		T("tn_pigeon", 12.78, -14.4 + 2.42 * i, 270)
		T("tn_pigeon", 13.22, -14.4 + 2.42 * i, 90)
	for i in 3:
		_shelf(24.5, -18.9 + 2.9 * i, 270, 2.88, 5.0)
	var desks := []
	for i in 3:                                                     # where it gets sorted, or was going to be
		desks.append([17.4 + 1.62 * i, -8.9, 0.0])
		T("tn_desk", desks[i][0], desks[i][1], 0)
	P("printer_hp", 17.1, -8.9, 180, 0.76)
	D(2, desks[1], -0.4, 0.0, 6.0)
	D(4, desks[1], 0.3, 0.05, -10.0)
	D(6, desks[2], 0.0, 0.0, 0.0)
	P("furniture/book_set", 21.2, -8.9, 200, 0.76)
	for e: Array in [[20.2, -20.0, 5], [21.4, -20.1, 352], [22.7, -20.1, 8]]:
		P("city/box_A", e[0], e[1], e[2])
	P("city/box_B", 21.35, -20.1, 20, 0.8)
	P("wheelie_bin", 10.5, -8.2, 90)
	P("wheelie_bin", 10.5, -6.0, 90)
	P("server_rack", 24.1, -9.2, 270)
	_deal([[9.6, -20.2, 180, 0.15], [18.6, -20.2, 0, 0.15], [11.0, -18.4, 30, 0.3], [14.0, -18.2, 60, 0.3], [16.4, -18.6, 20, 0.3], [11.5, -16.6, 60, 0.3], [11.4, -14.0, 90, 0.3], [11.3, -11.6, 90, 0.3], [14.6, -15.6, 270, 0.2],
			[14.7, -13.4, 270, 0.25], [14.6, -11.2, 270, 0.2], [13.0, -9.9, 0, 0.15], [23.2, -18.6, 270, 0.2], [23.2, -16.4, 270, 0.2], [23.2, -13.8, 270, 0.2], [23.1, -11.4, 270, 0.2],
			[17.4, -10.0, 0, 0.12], [19.0, -10.0, 0, 0.12], [20.7, -10.0, 0, 0.12], [16.0, -7.4, 20, 0.3], [18.6, -7.3, 160, 0.3], [20.8, -6.6, 200, 0.3], [13.2, -7.0, 180, 0.3], [14.6, -5.7, 180, 0.15], [17.0, -5.8, 180, 0.2], [19.0, -5.7, 180, 0.12]],
			[["med_sack", 9], ["file_box", 6], ["office_chair", 4], ["trash_can", 1]], "city/box_B", 3)
	k.b("tn_speaker", 8.255, -19.9, 90, {"loose": true, "y": 4.2, "power": 2})


func _boss() -> void:
	for e: Array in [[12, 24.80, -8.2, 270], [11, 14.0, -20.80, 0], [13, 21.2, -20.80, 0]]:      # (the mail room's tall walls)
		S(e[0], e[1], 3.7, e[2], e[3], {"size": [1.7, 1.7, 1.5]})
	var y := DECK
	var desk := [0.5, -7.4, 180.0, y]
	k.b("tn_desk", 0.5, -7.4, 180, {"loose": true, "look": 2, "y": y, "size": [1.4, 1.0, 1.15]})
	D(3, desk, 0.0, 0.1, 180.0)      # (for whoever comes to complain)
	D(0, desk, -0.75)
	D(4, desk, 0.7)
	S(1, 0.5, y + 1.9, BACK - 0.02, 180)
	S(5, -4.6, y + 2.0, BACK - 0.02, 180)
	P(chair, 0.5, -6.3, 180, y)                                     # the manager waits too
	for e: Array in [["office_chair", -0.3, -9.0, 10], ["office_chair", 1.4, -9.1, 340], ["furniture/couch", -3.4, -13.9, 0], ["furniture/lamp_standing", -5.4, -14.1, 0], ["bookcase_tall_plain", -4.2, -5.3, 180],
			["bookcase_tall_plain", 4.4, -5.3, 180], ["bookcase_tall_plain", 5.6, -5.3, 180], ["furniture/cabinet_medium", 6.0, -13.9, 0], ["office_plant", 7.2, -6.0, 40], ["office_plant", -6.2, -6.0, 200],
			["file_box", 3.4, -13.9, 12], ["file_box", 4.3, -13.8, 350], ["trash_can", 2.4, -7.0, 0], ["water_cooler", -2.6, -5.5, 180], ["file_box", -1.2, -12.0, 60]]:
		P(e[0], e[1], e[2], e[3], y)
	P("printer_hp", 6.0, -13.9, 0, y + 0.76)
	# a table for meetings, and two more desks: everybody is back in 5 minutes
	for i in 2:
		k.b("tn_desk", 3.2 + 1.62 * i, -11.55, 0, {"loose": true, "y": y})      # (back to back: one sits at a desk's -z side)
		k.b("tn_desk", 3.2 + 1.62 * i, -10.78, 180, {"loose": true, "y": y})
		P("office_chair", 3.2 + 1.62 * i, -12.75, 0, y)
		P("office_chair", 3.4 + 1.5 * i, -9.6, 180, y)
	D(3, [3.9, -11.2, 180.0, y], 0.0)
	D(5, [4.6, -11.0, 180.0, y], 0.3)
	D(4, [3.0, -11.2, 180.0, y], 0.2, 0.0, 20.0)
	for e: Array in [[-3.2, -10.9, 180.0], [-4.9, -7.6, 90.0]]:
		k.b("tn_desk", e[0], e[1], e[2], {"loose": true, "look": 1, "y": y})
		D(3, [e[0], e[1], e[2], y], 0.4, 0.1)
		D(1, [e[0], e[1], e[2], y], 0.65, -0.15)
	P("office_chair", -3.2, -9.9, 180, y)
	P("office_chair", -5.9, -7.6, 90, y)
	k.b("tn_plant", 7.2, -14.3, 0, {"loose": true, "y": y})
	k.b("tn_plant", -6.3, -14.3, 60, {"loose": true, "y": y})
	for x: float in [-2.4, 3.2]:                                    # the same painting again, and what it is all about
		S(1 if x < 0.0 else 0, x, y + 1.95, BACK - 0.02, 180)
	k.b("tn_board", 0.5, -14.9, 0, {"loose": true, "y": y + 2.2, "power": 1, "size": [0.62, 0.62, 0.62]})
