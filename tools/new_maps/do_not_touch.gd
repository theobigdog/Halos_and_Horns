# Do Not Touch: a museum at closing time, all indoors, 52 x 50 m. Writes the map file; "-- --ship" writes maps/do_not_touch.json, "--rough"
# leaves the clutter out.
#   godot --headless --path . -s res://tools/new_maps/do_not_touch.gd [-- --ship]
# North is -z. In the middle the great hall under its glass dome, 24 x 24 m, with the dinosaur, two stairs behind it and a balcony all
# round at 4 m. Round it a ring of rooms: arms and armor, modern art, lost worlds; paintings west, everyday life east; gift shop, front hall
# (the angels' start), store (the demons'). Every room has two ways in or more.
# Hatches: BOTH teams, crouching, from the gift shop to the paintings and from the store to everyday life. Demons only, through the dark
# vents: arms to modern art, into the dinosaur's plinth, and the passage behind the room sets.
# Rooms are shells of museum_pieces.gd (_shell); every wall between two rooms has a side of its own in each. Floor at 0.02.
# do_not_touch_cut is the same map without its ceilings and upper walls, for a look from above. Every place and number is a first guess.
# Not used by the game.
extends SceneTree

const F := 0.02                  # top of every floor
const UP := 4.0                  # the balcony, over the floor
const HALL := 0
const PAINT := 1
const MODERN := 2
const ARMS := 3
const LOST := 4
const HOME := 5
const STORE := 6
const COFFER := 0                # ceilings
const SKY := 1
const SPOTS := 2
const WARM := "#ffd9a6"          # on the exhibits
const DUSK := "#7fa6e8"          # through the dome
const PALE := "#e9efff"          # modern art

var k: RefCounted
var wires := 0                   # links given out: one for each room's lamps; 9 is the alarm's
var gaps := []                   # openings: [along x?, the line, its middle on it, how wide the piece is, "opening" / "hatch" / "vent"]
var Room: GDScript = load("res://scripts/museum_room.gd")
var Things: GDScript = load("res://scripts/museum_things.gd")
var Pictures: GDScript = load("res://scripts/paintings.gd")
var Racks: GDScript = load("res://scripts/well_done_shapes.gd")


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Do Not Touch", 26.7, 6, {"time": "dusk", "weather": "clear", "backdrop": "none", "mood": "closing_time",
			"ceiling": 14, "ground_color": "#1d1f26", "wall_color": "#23252d"})
	k.floors = func(_x: float, _z: float) -> float: return F
	_plan()
	_rotunda()
	_front_hall()
	_modern()
	_arms()
	_lost()
	_paintings()
	_everyday()
	_shop()
	_store()
	if not "--rough" in OS.get_cmdline_user_args():
		_clutter()
	k.shrine(0.0, -19.0, 0.03)   # (in the middle of modern art, the room farthest from both starts: one more thing nobody understands)
	k.finished = true
	k.save("do_not_touch")
	if not "--ship" in OS.get_cmdline_user_args():
		_cut()
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


func _cut() -> void:
	k.pieces = k.pieces.filter(func(p: Dictionary) -> bool: return not p.get("kind", "") in ["mu_ceiling", "mu_dome", "wd_ceiling"] and not p.has("over")).duplicate(true)
	for p: Dictionary in k.pieces:   # (walls down to a man's height and a half)
		if p.get("kind", "") in ["mu_wall", "mu_opening", "mu_hatch", "mu_vent"]:
			p["size"][1] = minf(p["size"][1], 0.97)
	for x in [-16.0, 0.0, 16.0]:
		for z in [-16.0, 0.0, 16.0]:
			k.light(x, 13.0, z, "#e6e2dc", 26.0, 5.0)
	k.said = []
	k.save("do_not_touch_cut")


# --- the shell

# An opening in the line between two rooms: `clear` m wide. along x: the line runs along x at z = `line`.
func _gap(along_x: bool, line: float, mid: float, clear: float, what := "opening") -> void:
	gaps.append([along_x, line, mid, {"opening": clear + 1.2, "hatch": 2.4, "vent": 1.5}[what], what])
	var deep := 3.2 if what == "opening" else 2.4
	k.take(mid if along_x else line, line if along_x else mid, clear + 0.3 if along_x else deep, deep if along_x else clear + 0.3, 0.0, "a doorway" if what == "opening" else "a " + what)


# One side of a room: from a to b along its line, facing `yaw`, h high, its openings cut.
func _side(along_x: bool, line: float, a: float, b: float, yaw: float, h: float, room: int) -> void:
	var q := gaps.filter(func(g: Array) -> bool: return g[0] == along_x and absf(float(g[1]) - line) < 0.01 and float(g[2]) > a and float(g[2]) < b)
	q.sort_custom(func(l: Array, r: Array) -> bool: return l[2] < r[2])
	var at := a
	for g: Array in q:
		var g0: float = float(g[2]) - float(g[3]) * 0.5
		if g0 < at - 0.01 or g0 + float(g[3]) > b + 0.01:
			k.said.append("an opening at %.1f on line %.1f does not fit between %.1f and %.1f" % [g[2], line, at, b])
		if g0 - at > 0.05:
			_wall("mu_wall", along_x, line, (at + g0) * 0.5, g0 - at, yaw, h, room)
		_wall("mu_" + str(g[4]), along_x, line, g[2], g[3], yaw, h, room)
		at = g0 + float(g[3])
	if b - at > 0.05:
		_wall("mu_wall", along_x, line, (at + b) * 0.5, b - at, yaw, h, room)


func _wall(kind: String, along_x: bool, line: float, mid: float, long: float, yaw: float, h: float, room: int) -> void:
	var out: float = {0.0: 1.0, 180.0: -1.0, 90.0: 1.0, 270.0: -1.0}[yaw] * 0.08
	var unit := 1.5 if kind == "mu_vent" else 3.0
	k.b(kind, mid if along_x else line + out, line + out if along_x else mid, yaw, {"loose": true, "look": room, "size": [snappedf(long / unit, 0.0001), snappedf(h / 3.0, 0.0001), 1.0]})
	if kind == "mu_wall":
		k.take(mid if along_x else line, line if along_x else mid, long if along_x else 0.34, 0.34 if along_x else long, 0.0, "a wall")


# A room: four sides and its ceiling at h. `lamps`: how far and how bright each of the ceiling's lamps shines; [] none.
func _shell(x0: float, z0: float, x1: float, z1: float, h: float, room: int, top: int, color := WARM, lamps := [8.0, 1.5]) -> void:
	var hh := h + (0.55 if top < 0 else float(Room.ceiling_up(top)) + 0.1)
	_side(true, z0, x0, x1, 0.0, hh, room)
	_side(true, z1, x0, x1, 180.0, hh, room)
	_side(false, x0, z0, z1, 90.0, hh, room)
	_side(false, x1, z0, z1, 270.0, hh, room)
	var mid := Vector2(x0 + x1, z0 + z1) * 0.5
	if top < 0:   # (the store's: boards on joists)
		k.b("wd_ceiling", mid.x, mid.y, 0, {"loose": true, "look": 3, "y": h, "size": [snappedf((x1 - x0) / 3.0, 0.0001), 1.0, snappedf((z1 - z0) / 3.0, 0.0001)]})
	else:
		k.b("mu_ceiling", mid.x, mid.y, 0, {"loose": true, "look": top, "y": h, "size": [snappedf((x1 - x0) / 3.0, 0.0001), 1.0, snappedf((z1 - z0) / 3.0, 0.0001)]})
	if lamps.is_empty():
		return
	var from: int = k.pieces.size()
	for p: Vector2 in Room.ceiling_lamps(x1 - x0, z1 - z0, maxi(top, 0)):
		_beam(Vector3(mid.x + p.x, F + h - 0.2, mid.y + p.y), Vector3(mid.x + p.x, 0.0, mid.y + p.y), color, 60.0, lamps[0], lamps[1])
	k.light(mid.x, F + h * 0.55, mid.y, color, maxf(x1 - x0, z1 - z0) * 0.62, lamps[2])   # (what the floor and the walls give back)
	if room != HALL:   # (on the room's switch; the exhibits' own lamps are not, so a dark gallery is never a black one)
		wires += 1
		for i in range(from, k.pieces.size()):
			k.pieces[i]["power"] = wires


# The switch of the room whose lamps are on link n, on the wall line at `line`, facing `yaw`.
func _switch(n: int, x: float, z: float, yaw: float) -> void:
	k.b("power_lever_wall_modern", x, z, yaw, {"loose": true, "y": 1.1, "power": n})
	k.take(x, z, 0.5, 0.5, 0.0, "a switch")


# A spotlight at `from` on `to`: light where it is wanted, none on the ceiling and none through a wall into the next room.
func _beam(from: Vector3, to: Vector3, color: String, angle: float, reach: float, energy: float) -> void:
	var d := (to - from).normalized()
	k.pieces.append({"type": "light", "pos": k._at(from.x, from.y, from.z), "rot": [snappedf(rad_to_deg(asin(d.y)), 0.1), snappedf(rad_to_deg(atan2(-d.x, -d.z)), 0.1) if absf(d.y) < 0.999 else 0.0, 0],
			"color": color, "range": reach, "energy": energy, "spot": true, "angle": angle, "always": true})


# An exhibit's own lamp, from the ceiling a little way in front of it.
func _lit(x: float, y: float, z: float, yaw: float, angle := 26.0, energy := 3.6) -> void:
	var out := Vector2(0, 1.7).rotated(-deg_to_rad(yaw))
	var top := 5.0
	if absf(x) < 12.0 and absf(z) < 12.0:
		top = 3.6                # (under the balcony)
	elif z > 12.0:
		top = 6.0 if absf(x) < 12.0 else 4.0
	var from := Vector3(x + out.x, F + top - 0.25, z + out.y)
	var to := Vector3(x, F + y, z)
	_beam(from, to, PALE if absf(x) < 12.0 and z < -12.0 else WARM, angle, from.distance_to(to) + 2.2, energy)


func _block(x: float, y: float, z: float, w: float, h: float, d: float, color: String, more := {}) -> void:
	var p := {"type": "block", "pos": k._at(x, y, z), "size": [w, h, d], "color": color}
	p.merge(more)
	k.pieces.append(p)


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
	if float(more.get("y", 0.0)) < 1.0 and not kind in ["uc_runner", "mu_label"]:
		var s: Vector3 = k.HB.size(kind) * (k.MapData.vec(more["size"]) if more.has("size") else Vector3.ONE)
		if kind == "mu_pedestal":
			s = Things.PEDESTALS[int(more.get("look", 0))]
		elif kind == "mu_case":
			s = Things.CASES[int(more.get("look", 0))]
		k.take(x, z, s.x, s.z, yaw, kind)


# A pedestal with its card on the front, and what stands on it ("": nothing. Some start empty, so that an empty one means nothing).
var cards := 0
func on(look: int, x: float, z: float, yaw := 0.0, id := "", turned := 0.0, more := {}) -> void:
	B("mu_pedestal", x, z, yaw, {"look": look})
	var s: Vector3 = Things.PEDESTALS[look]
	if not look in Things.ROUND and s.y > 0.35:
		var out := Vector2(0, s.z * 0.5 + 0.004).rotated(-deg_to_rad(yaw))
		k.b("mu_label", x + out.x, z + out.y, yaw, {"loose": true, "look": cards % 16, "y": minf(s.y - 0.34, 0.66)})
		cards += 7
	_lit(x, s.y + 0.25, z, yaw)      # (an empty one as well)
	if id != "":
		S(id, x, z, fposmod(yaw + turned, 360.0), s.y + 0.004, more)


func rope(x0: float, z0: float, x1: float, z1: float, look := 0) -> void:
	var d := Vector2(x1 - x0, z1 - z0)
	B("queue_rope", (x0 + x1) * 0.5, (z0 + z1) * 0.5, rad_to_deg(-d.angle()), {"look": look, "size": [snappedf((d.length() + 0.36) / 2.0, 0.001), 1.0, 1.0]})


func _plan() -> void:
	_gap(false, -12.0, -19.0, 2.4)            # arms, modern art
	_gap(false, 12.0, -19.0, 2.4)             # modern art, lost worlds
	_gap(true, -12.0, -19.0, 2.4)             # arms, paintings
	_gap(true, -12.0, 19.0, 2.4)              # lost worlds, everyday life
	_gap(true, -12.0, 0.0, 3.0)               # modern art, great hall: between the stairs' feet
	_gap(false, -12.0, 0.0, 2.4)              # paintings, great hall
	_gap(false, 12.0, 0.0, 2.4)               # great hall, everyday life
	_gap(true, 12.0, 0.0, 6.0)                # front hall, great hall: the dinosaur side on
	_gap(true, 12.0, -16.0, 2.4)              # paintings, gift shop
	_gap(true, 12.0, 16.0, 2.4)               # everyday life, store
	_gap(false, -12.0, 15.5, 2.4)             # gift shop, front hall
	_gap(false, 12.0, 14.5, 1.8)              # front hall, store: off to one side, the starts don't see each other
	_gap(true, 12.0, -23.5, 1.1, "hatch")     # gift shop, paintings: both teams
	_gap(true, 12.0, 22.5, 1.1, "hatch")      # store, everyday life: both teams
	_gap(false, -12.0, -24.4, 0.55, "vent")   # arms, modern art: demons
	_gap(false, 12.0, -13.6, 0.55, "vent")    # modern art, lost worlds: demons
	_shell(-12, -12, 12, 12, 8.0, HALL, COFFER, WARM, [])
	k.pieces.pop_back()                       # (its ceiling is the dome's)
	_shell(-26, -26, -12, -12, 5.0, ARMS, SPOTS, WARM, [7.5, 1.6, 0.75])
	_shell(-12, -26, 12, -12, 5.0, MODERN, SKY, PALE, [7.5, 0.8, 0.6])
	_shell(12, -26, 26, -12, 5.0, LOST, SPOTS, WARM, [7.5, 1.3, 0.7])
	_shell(-26, -12, -12, 12, 5.0, PAINT, SKY, WARM, [7.5, 1.3, 0.8])
	_shell(12, -12, 26, 12, 5.0, HOME, SPOTS, WARM, [7.5, 1.4, 0.8])
	_shell(-26, 12, -12, 24, 4.0, HOME, SKY, WARM, [6.5, 1.1, 0.7])
	_shell(-12, 12, 12, 24, 6.0, HALL, COFFER, WARM, [8.5, 1.1, 0.7])
	_shell(12, 12, 26, 24, 4.0, STORE, -1, "#ffe2b8", [6.5, 1.0, 0.5])
	# their switches, each beside a doorway: in the order of the rooms above
	var n := 0
	for e: Array in [[-17.0, -12.275, 180], [2.7, -12.275, 180], [21.0, -12.275, 180], [-12.275, 2.0, 270], [12.275, 2.0, 90], [-12.275, 17.5, 270], [12.275, 16.4, 90]]:
		n += 1
		_switch(n, e[0], e[1], e[2])
	# over the doorways, what is behind them
	for e: Array in [[-11.835, 0.0, 90, 5], [0.0, -11.835, 0, 6], [11.835, 0.0, 270, 8], [-11.835, -19.0, 90, 4], [11.835, -19.0, 270, 7], [-19.0, -11.835, 0, 4], [19.0, -11.835, 0, 7], [-12.165, 0.0, 270, 10], [12.165, 0.0, 90, 10]]:
		k.b("mu_sign", e[0], e[1], e[2], {"loose": true, "look": e[3], "y": 3.05})
	# floors
	k.g("marble", 0, 0, 18, 18, {"y": F - 0.1, "thick": 0.1, "style": 1})
	for e: Array in [[0.0, -10.5, 24.0, 3.0], [0.0, 10.5, 24.0, 3.0], [-10.5, 0.0, 3.0, 18.0], [10.5, 0.0, 3.0, 18.0]]:
		k.g("marble", e[0], e[1], e[2], e[3], {"y": F - 0.1, "thick": 0.1, "style": 2})
	k.g("marble", 0, 18, 24, 12, {"y": F - 0.1, "thick": 0.1, "style": 1})
	k.g("concrete", 0, -19, 24, 14, {"y": F - 0.1, "thick": 0.1})
	k.g("paving", -19, -19, 14, 14, {"y": F - 0.1, "thick": 0.1})
	k.g("granite", 19, -19, 14, 14, {"y": F - 0.1, "thick": 0.1, "style": 2})
	k.g("concrete", 19, 18, 14, 12, {"y": F - 0.1, "thick": 0.1})
	_boards(-26, -12, 14, 24, "dungeon/floor_wood_large", 1)
	_boards(12, -12, 14, 24, "dungeon/floor_wood_large", 1)
	_boards(-26, 12, 14, 12, "dungeon/floor_wood_small", 0)


# Boards from (x0, z0): whole tiles scaled to fill it.
func _boards(x0: float, z0: float, w: float, d: float, id: String, look: int) -> void:
	var s := 1.5 if "small" in id else 3.0
	var nx := roundi(w / s)
	var nz := roundi(d / s)
	var kx := w / (nx * s)
	var kz := d / (nz * s)
	var p := {"type": "model", "model": id, "pos": [snappedf(x0 + s * kx * 0.5, 0.0001), snappedf(F - 0.113, 0.001), snappedf(z0 + s * kz * 0.5, 0.0001)],
		"repeat": nx if kx >= kz else nz, "repeat2": nz if kx >= kz else nx}   # (a tile repeats along its longer side first: models.gd row_step)
	if absf(kx - 1.0) > 0.001 or absf(kz - 1.0) > 0.001:
		p["size"] = [snappedf(kx, 0.0001), 1.0, snappedf(kz, 0.0001)]
	if look > 0:
		p["look"] = look
	k.pieces.append(p)


# --- the great hall

func _rotunda() -> void:
	B("mu_dome", 0, 0, 0, {"y": 8.0})
	B("mu_dino", 0, 0.6)
	# the balcony: long sides north and south, short ones between
	var y := UP - 0.3
	B("mu_balcony", 0, -10.5, 0, {"y": y, "size": [8.0, 1.0, 1.0]})
	B("mu_balcony", 0, 10.5, 180, {"y": y, "size": [8.0, 1.0, 1.0]})
	B("mu_balcony", -10.5, 0, 90, {"y": y, "size": [6.0, 1.0, 1.0]})
	B("mu_balcony", 10.5, 0, 270, {"y": y, "size": [6.0, 1.0, 1.0]})
	for sg: float in [-1.0, 1.0]:
		B("mu_stair", sg * 5.25, -8.1, 0, {"look": 0 if sg < 0.0 else 1})
		for x: float in [-3.0, 3.0]:
			B("mu_column", x, sg * 9.35)
			B("mu_column", sg * 9.35, x)
		B("mu_column", sg * 9.35, 9.35, 0, {"look": 1})
		B("mu_column", sg * 9.35, -9.35, 0, {"look": 1})
	# its railing: 3 m lengths along the inner edge, open where the stairs land
	for i in 6:
		var a := -7.5 + 3.0 * i
		k.b("gilt_balustrade", a, 9.2, 0, {"loose": true, "y": UP})
		if absf(a) < 2.0:
			k.b("gilt_balustrade", a, -9.2, 0, {"loose": true, "y": UP})
		for sg: float in [-1.0, 1.0]:
			if a > -7.0:
				k.b("gilt_balustrade", sg * 9.2, a, 90, {"loose": true, "y": UP})
	# light: the dusk from above, warm pools on the beast and under the balcony
	_beam(Vector3(0, 13.0, 0), Vector3.ZERO, DUSK, 46.0, 16.0, 2.2)
	k.light(0, 9.0, 0, DUSK, 15.0, 1.0)
	for x: float in [-1.0, 1.0]:                      # from the balcony, on the skull, the ribs and the tail
		_beam(Vector3(x * 7.5, 7.4, 8.6), Vector3(x * 3.2, 2.4, 0.6), WARM, 32.0, 15.0, 5.0)
	_beam(Vector3(0, 7.4, 8.6), Vector3(0, 2.4, 0.6), WARM, 34.0, 15.0, 4.4)
	for a: Array in [[-10.5, -10.5], [10.5, -10.5], [-10.5, 10.5], [10.5, 10.5], [-10.5, 0.0], [10.5, 0.0]]:
		k.light(a[0], F + 2.9, a[1], WARM, 5.0, 0.7)
		k.light(a[0], UP + 2.2, a[1], WARM, 5.5, 0.7)
	rope(-5.1, 3.6, 5.1, 3.6)   # (an odd number of bays: no post before the name plate)
	rope(-5.1, -2.4, 5.1, -2.4)
	k.b("mu_sign", 0, 11.835, 180, {"loose": true, "look": 0, "y": UP + 0.75})
	# urns and busts' places along the walls, some empty
	for e: Array in [[-10.9, -6.0, 90, "acre_urn"], [-10.9, 6.0, 90, ""], [10.9, -6.0, 270, ""], [10.9, 6.0, 270, "acre_urn"], [-7.0, 11.0, 180, "med_jar"], [7.0, 11.0, 180, ""]]:
		on(3 if e[3] != "acre_urn" else 1, e[0], e[1], e[2], e[3])


# --- the front of the house

func _front_hall() -> void:
	B("mu_doors", 0, 23.83, 180, {"look": 0})
	B("mu_desk", 6.6, 18.6, 180)
	B("power_button_modern", 5.1, 18.095, 180, {"y": 1.1, "power": 9})
	k.starts(Vector2(-2.2, 20.4), Vector2(21.5, 19.0))
	# the queue to the desk
	rope(1.2, 16.4, 8.8, 16.4)
	rope(1.2, 14.9, 6.8, 14.9)
	# the alarm: two bells and red lamps in every room, all of them on the button, and nothing else ever sets it off
	for a: Array in [[0.0, 5.2, 13.2], [0.0, 7.0, 0.0], [-19.0, 4.4, 0.0], [19.0, 4.4, 0.0], [0.0, 4.4, -19.0], [-19.0, 4.4, -19.0], [19.0, 4.4, -19.0], [-19.0, 3.4, 18.0], [19.0, 3.4, 18.0]]:
		k.pieces.append({"type": "light", "pos": k._at(a[0], a[1], a[2]), "color": "#ff2a1c", "range": 9.0, "energy": 3.2, "always": true, "power": 9, "power_start": "off", "flicker": 6.0})
	k.b("mu_bell", 11.76, 18.6, 270, {"loose": true, "y": 2.9, "power": 9})
	k.b("mu_bell", 5.0, 11.76, 180, {"loose": true, "y": 2.9, "power": 9})
	k.b("mu_sign", 6.6, 23.835, 180, {"loose": true, "look": 9, "y": 2.7})
	k.b("mu_sign", -6.6, 23.835, 180, {"loose": true, "look": 1, "y": 2.7})
	for x: float in [-9.0, -4.6]:
		S("city/bench", x, 22.6, 180)
	on(1, -8.4, 14.6, 0, "acre_urn")


func _modern() -> void:
	# white blocks in a loose grid round the shrine; plain things, taken very seriously
	for e: Array in [[1, -8.0, -22.5, "restaurant/chair_A"], [0, -4.5, -23.4, "med_bucket"], [0, 4.5, -23.4, "fruit_bananas_yellow"], [1, 8.0, -22.5, "furniture/chair_stool"],
			[1, -8.0, -15.6, "med_bucket"], [0, 8.4, -15.2, ""], [6, -4.6, -14.4, "town_bin"], [4, 5.4, -14.9, "fire_extinguisher"]]:
		on(e[0], e[1], e[2], 0.0 if e[2] < -19.0 else 180.0, e[3])
	_beam(Vector3(0, 4.7, -19), Vector3(0, 0, -19), PALE, 34.0, 7.0, 1.8)   # (the shrine gets a lamp like any other exhibit)


func _arms() -> void:
	for e: Array in [[2, -23.6, -14.6, "med_dummy"], [5, -19.0, -24.6, "weapon_halberd"], [2, -14.4, -24.0, ""]]:
		on(e[0], e[1], e[2], 90.0 if e[1] < -20.0 else 0.0, e[3])
	B("mu_case", -19.0, -18.6, 0, {"look": 2})
	_lit(-19.0, 1.2, -18.6, 0, 32.0, 4.0)
	S("weapon_longsword", -19.6, -18.6, 0, float(Things.CASE_FLOOR[2]) + 0.004)
	for z: float in [-23.0, -20.6]:
		S("medieval/weaponrack", -25.2, z, 90)
	S("medieval/target", -13.2, -14.4, 270)


func _lost() -> void:
	B("bone_spine", 18.2, -20.0, 20, {"size": [0.62, 0.62, 0.62]})
	for e: Array in [[1, 14.4, -24.0, "halloween/skull"], [0, 23.6, -24.4, "halloween/ribcage"], [5, 22.8, -13.8, "halloween/bone_C"], [1, 24.0, -18.0, ""]]:
		on(e[0], e[1], e[2], 0.0 if e[2] < -19.0 else 180.0, e[3])
	B("mu_case", 14.6, -14.6, 180, {"look": 1})
	_lit(14.6, 1.2, -14.6, 180, 32.0, 4.0)
	_lit(18.2, 0.6, -20.0, 0, 42.0, 4.0)


func _paintings() -> void:
	# benches down the middle; a wall across, open at both ends, so the gallery has no straight view from end to end
	for z: float in [-5.0, 5.0]:
		_panel(-19.0, z, 6.0, PAINT)
	for z: float in [-8.6, 0.0, 8.6]:
		S("halloween/bench", -19.0, z, 0)
	for z: float in [-9.0, -4.5, 4.5, 9.0]:
		_lit(-25.7, 1.9, z, 90, 38.0, 4.0)   # (each picture's)
		on(2 if z < 0.0 else 7, -13.2, z, 270, "med_jar" if z in [-9.0, 4.5] else "")


# A wall standing free, both faces a room's own.
func _panel(x: float, z: float, w: float, room: int, h := 3.2) -> void:
	for yaw: float in [0.0, 180.0]:
		k.b("mu_wall", x, z + (0.08 if yaw == 0.0 else -0.08), yaw, {"loose": true, "look": room, "size": [snappedf(w / 3.0, 0.0001), snappedf(h / 3.0, 0.0001), 1.0]})
	k.take(x, z, w, 0.5, 0.0, "a panel")


# Four rooms of long ago (last Tuesday), open to the visitors, along the east wall; behind them a passage 0.55 m wide: demons only.
func _everyday() -> void:
	var back := 25.84 - 0.55 - 0.16      # the sets' back walls: the passage between them and the room's wall
	for i in 4:
		var z := -7.5 + 5.0 * i
		_across(back, z, 4.4, 270)
		for sg: float in [-1.0, 1.0]:   # its sides, 3.4 m deep
			for yaw: float in [0.0, 180.0]:
				k.b("mu_wall", back - 1.7, z + sg * 2.2 + (0.08 if yaw == 0.0 else -0.08), yaw, {"loose": true, "look": HOME, "size": [1.1333, 0.9333, 1.0]})
			k.take(back - 1.7, z + sg * 2.2, 3.4, 0.4, 0.0, "a set's side")
		k.light(back - 1.8, F + 2.3, z, WARM, 4.4, 1.1)
		rope(back - 3.9, z - 0.95, back - 3.9, z + 0.95)   # (a way in on either side of it)
	S("furniture/couch", back - 1.0, -7.5, 270)
	S("restaurant/fridge_A", back - 1.2, -3.6, 270)
	S("furniture/bed_single_A", back - 1.5, 2.5, 270)
	S("furniture/armchair", back - 1.2, 7.5, 250)


func _across(x: float, z: float, w: float, yaw: float) -> void:   # a set's back wall, papered on both sides
	for y: float in [yaw, fposmod(yaw + 180.0, 360.0)]:
		k.b("mu_wall", x + (0.08 if y == 90.0 else -0.08), z, y, {"loose": true, "look": HOME, "size": [snappedf(w / 3.0, 0.0001), 0.9333, 1.0]})
	k.take(x, z, 0.4, w, 0.0, "a set's back")


func _shop() -> void:
	for z: float in [16.0, 19.4]:
		for sg: float in [-1.0, 1.0]:
			B("mu_shelf", -20.0, z + sg * 0.27, 0.0 if sg > 0.0 else 180.0, {"size": [2.0, 0.8, 1.0]})
	for x: float in [-24.0, -21.4, -18.8]:
		B("mu_shelf", x, 23.55, 180, {"size": [1.2, 1.0, 1.0]})
	k.b("mu_sign", -11.835, 15.5, 90, {"loose": true, "look": 3, "y": 3.1})


func _store() -> void:
	B("mu_doors", 25.83, 18.0, 270, {"look": 1})
	# racks in two rows, so that nobody sees across from door to door
	for x: float in [15.6, 19.4]:
		B("wd_rack", x, 16.6, 0, {"look": 0})
	B("wd_rack", 16.0, 23.4, 180, {"look": 0})
	# the crate tunnel to the hatch: big crates either side and across the top
	B("mu_crates", 22.5, 13.95)
	S("crate", 24.9, 22.8, 4)
	S("crate", 24.9, 21.7, 90)
	S("barrel", 13.2, 23.0, 0)


# --- the clutter: what a museum has standing about, and what the day left behind

# A picture on a wall: (x, z) on the wall's face, its middle `up` over the floor; and its card beside it, which says nothing about it.
func _pic(x: float, z: float, yaw: float, up: float, canvas: int, frame: int, picture: int, card := true, base := 0.0) -> void:
	var s: Vector3 = Pictures.outer(canvas, frame)
	var out := Vector2(0, 1).rotated(-deg_to_rad(yaw))
	var side := Vector2(1, 0).rotated(-deg_to_rad(yaw))
	var at := Vector2(x, z) + out * (s.z * 0.5 + 0.012)
	k.prop("painting", at.x, at.y, yaw, base + up - s.y * 0.5, {"canvas": canvas, "frame": frame, "picture": picture})
	if card:
		var c := Vector2(x, z) + side * (s.x * 0.5 + 0.32) + out * 0.011
		k.b("mu_label", c.x, c.y, yaw, {"loose": true, "look": cards % 16, "y": base + 1.32})
		cards += 7


# Goods on shelves: rows from the bottom, each spread along `w` m; "": a gap.
func _goods(x: float, z: float, yaw: float, tops: Array, rows: Array, w: float, more := {}) -> void:
	for i in rows.size():
		var ids: Array = rows[i]
		var each := w / maxi(ids.size(), 1)
		for j in ids.size():
			if ids[j] == "":
				continue
			var at := Vector2(-w * 0.5 + each * (j + 0.5) + [0.03, -0.03, 0.01][(i + j) % 3], 0.015 * ((i * 3 + j) % 3 - 1)).rotated(-deg_to_rad(yaw))
			var m: Dictionary = more.duplicate()
			var s: Vector3 = k.size_of(ids[j])
			var turn: float = yaw + [0.0, 6.0, -5.0, 3.0][(i + 2 * j) % 4]
			if minf(s.x, s.z) > 0.84 and not m.has("scale"):
				m["scale"] = 0.55
			elif s.z > 0.8 and s.x < s.z:
				turn += 90.0
			P(ids[j], x + at.x, z + at.y, fposmod(turn, 360.0), float(tops[i]) + 0.005, m)


# One on another.
func _pile(ids: Array, x: float, z: float, yaw: float, y := 0.0) -> void:
	for i in ids.size():
		P(ids[i], x, z, fposmod(yaw + [0.0, 7.0, -5.0, 11.0][i % 4], 360.0), snappedf(y, 0.001))
		y += k.size_of(ids[i]).y + 0.004


func _clutter() -> void:
	_c_hall()
	_c_paintings()
	_c_modern()
	_c_arms()
	_c_lost()
	_c_everyday()
	_c_shop()
	_c_store()


func _c_hall() -> void:
	# the front hall: benches with what people forgot on them, plants, umbrellas by the doors, the desk
	P("yard_umbrella_red", 3.0, 23.2, 12)
	P("yard_umbrella_blue", 3.5, 23.35, 200)
	P("yard_umbrella_yellow", -2.7, 23.3, 80)
	P("city/trash_A", 2.4, 22.9, 180)
	P("city/trash_A", -11.3, 17.6, 90)
	P("flower_pot_geraniums", -10.9, 23.1, 40)
	P("flower_pot_geraniums", 10.9, 23.1, 0)
	P("med_jar", -11.2, 13.2, 0)
	P("med_jar", 11.2, 21.2, 0)
	P("books", -9.3, 22.55, 170, 0.47)
	P("sport_racket_bag", -5.4, 21.6, 70)
	P("plush_raccoon", -4.2, 22.55, 190, 0.47)
	P("winter_present_flat", 10.6, 19.6, 95)
	P("flower_vase_roses", 5.0, 18.75, 0, 1.11)
	P("books", 7.5, 18.7, 200, 1.11)
	P("printer_hp", 8.2, 18.6, 0, 1.11)
	P("furniture/chair_C", 7.2, 20.2, 185)
	P("furniture/chair_stool", 5.6, 20.3, 0)
	P("fire_extinguisher", 11.5, 22.4, 270)
	P("med_lectern", -3.9, 13.0, 0)
	P("sport_tricycle", -7.2, 18.6, 130)
	# the great hall: benches round the beast, pots by the pillars
	for e: Array in [[-6.6, 7.4, 0], [6.6, 7.4, 0], [-7.7, -4.8, 90], [7.7, -4.8, 270]]:
		P("city/bench", e[0], e[1], e[2])
	for e: Array in [[-9.0, 10.6], [9.0, 10.6], [-11.2, -9.4], [11.2, -9.4], [-11.2, 2.4], [11.2, -2.4]]:
		P("evil_pot_watchers" if e[0] == -11.2 and e[1] > 0.0 else "flower_pot_geraniums", e[0], e[1])
	P("furniture/book_single", 6.3, 7.35, 30, 0.47)
	P("sandbox_pail", -5.2, 6.7, 0)
	P("pool_ducky_yellow", 4.1, 4.4, 200)
	P("fire_extinguisher", -11.6, -4.2, 90)
	P("fire_extinguisher", 11.6, 4.2, 270)
	P("city/trash_A", 2.6, 11.4, 180)
	P("tool_level", -3.4, -2.0, 15)
	P("tool_box", -2.6, -2.75, 0)
	P("med_bucket", 3.0, -3.0, 0)
	P("tool_brush", 3.7, -2.9, 65)
	# up on the balcony: pictures all round, chairs for those who have had enough, a few things in storage
	var y := UP
	for e: Array in [[-6.0, 11.845, 180, 4, 0, 3], [-2.0, 11.845, 180, 3, 0, 5], [2.0, 11.845, 180, 4, 0, 11], [6.0, 11.845, 180, 5, 0, 6],
			[-11.845, -5.0, 90, 4, 0, 12], [-11.845, 0.0, 90, 1, 2, 16], [-11.845, 5.0, 90, 4, 0, 9], [11.845, -5.0, 270, 4, 0, 13], [11.845, 0.0, 270, 1, 2, 20], [11.845, 5.0, 270, 4, 0, 21]]:
		_pic(e[0], e[1], e[2], 1.75, e[3], e[4], e[5], true, y)
	for e: Array in [["furniture/armchair", -10.9, 9.6, 100], ["furniture/chair_A_wood", 10.9, 10.7, 215], ["furniture/chair_A_wood", 9.9, 11.0, 185], ["med_jar", 11.2, -10.9, 0],
			["acre_urn", -11.2, -11.0, 0], ["furniture/lamp_standing", -11.1, 10.9, 0], ["city/bench", 0.0, -11.2, 0], ["flower_pot_geraniums", -3.4, -11.3, 0], ["flower_pot_geraniums", 3.4, -11.3, 0],
			["furniture/book_single", 0.4, -11.2, 20], ["dungeon/trunk_medium_A", 11.1, 2.6, 270], ["med_candles", -11.2, -7.6, 90], ["city/trash_A", 11.4, 7.6, 270]]:
		P(e[0], e[1], e[2], e[3], y + (0.47 if e[0] == "furniture/book_single" else 0.0))


func _c_paintings() -> void:
	# the west wall under its lamps, the two walls across, the ends; one hook has nothing on it
	for e: Array in [[-9.0, 4, 0, 3], [-6.7, 1, 0, 6], [-4.5, 4, 0, 0], [-2.2, 2, 2, 9], [0.0, 6, 0, 7], [2.2, 2, 2, 1], [4.5, 5, 0, 14], [6.8, 3, 0, 16], [9.0, 4, 0, 22], [11.0, 0, 1, 23]]:
		_pic(-25.845, e[0], 90, 1.95, e[1], e[2], e[3])
	for e: Array in [[-20.4, -5.155, 180, 4, 0, 10], [-17.7, -5.155, 180, 1, 0, 2], [-20.4, -4.845, 0, 2, 0, 8], [-17.8, -4.845, 0, 5, 0, 18],
			[-20.3, 4.845, 180, 5, 0, 19], [-17.8, 4.845, 180, 2, 0, 12], [-20.4, 5.155, 0, 1, 0, 24], [-17.7, 5.155, 0, 4, 0, 11]]:
		_pic(e[0], e[1], e[2], 1.8, e[3], e[4], e[5])
	for e: Array in [[-24.0, -11.845, 0, 5, 0, 15], [-14.2, -11.845, 0, 2, 0, 4], [-19.4, 11.845, 180, 4, 0, 25], [-13.6, 11.845, 180, 1, 0, 17]]:
		_pic(e[0], e[1], e[2], 1.9, e[3], e[4], e[5])
	# somebody is copying the one in the middle, and has gone home
	P("furniture/chair_stool_wood", -22.7, 0.4, 0)
	P("med_lectern", -23.4, 0.1, 270)
	P("tool_paint_white", -22.4, -0.6, 0)
	P("tool_paint_red", -22.0, -0.2, 0)
	P("tool_brush", -22.9, -0.9, 100)
	P("tool_brush_medieval", -21.8, 0.4, 30)
	k.prop("painting", -23.9, 1.4, 75, 0.0, {"canvas": 2, "frame": 3, "picture": 7})
	P("halloween/bench", -19.0, -3.2, 0)
	P("halloween/bench", -19.0, 3.2, 0)
	P("books", -19.4, 0.0, 15, 0.42)
	P("furniture/book_single", -18.6, 8.6, 200, 0.42)
	P("flower_pot_geraniums", -25.3, -11.3, 0)
	P("flower_pot_geraniums", -12.7, 11.3, 0)
	P("fire_extinguisher", -12.4, -2.9, 270)
	P("city/trash_A", -12.6, 3.1, 270)
	P("furniture/chair_C", -25.2, 10.0, 90)
	P("med_jar", -12.9, -11.2, 0)


func _c_modern() -> void:
	# more plain things, shown with the greatest respect
	for e: Array in [[1, -10.4, -19.0, 90, "wheelie_bin"], [4, 9.6, -20.6, 270, "trash_bag_pile"], [0, -6.6, -19.3, 90, "tool_tape"], [6, 6.7, -18.0, 270, "tool_drill"], [0, -2.2, -24.8, 0, "fruit_pineapple_big"],
			[2, 2.4, -24.8, 0, "restaurant/ketchup"], [5, -10.3, -23.0, 90, "tool_spade"], [0, 10.6, -24.4, 0, "sport_basketball"]]:
		on(e[0], e[1], e[2], e[3], e[4])
	for i in 5:   # five chairs in a row: a work, or where the attendant's friends sit
		P("restaurant/chair_B", 3.9 + 0.85 * i, -12.65, 180)
	for i in 3:
		P("med_bucket", -3.6 - 0.8 * i, -12.7, 0)
	P("town_bin", -10.9, -12.9, 0)
	P("fire_extinguisher", 11.5, -14.9, 270)
	P("fire_extinguisher", -11.5, -16.7, 90)
	P("furniture/chair_C", 11.2, -23.2, 270)
	P("yard_umbrella_rainbow", -11.4, -25.3, 0)
	P("tool_sawhorse", -6.6, -25.2, 4)
	P("beach_ring", 6.6, -25.2, 0)
	P("fruit_banana_giant", 3.6, -17.0, 40)
	P("tool_box", -7.4, -14.0, 100)
	for e: Array in [[-11.845, -21.4, 90, 3, 3, 1], [11.845, -17.2, 270, 5, 3, 9], [-8.9, -25.845, 0, 4, 3, 21], [8.6, -25.845, 0, 3, 3, 12]]:
		_pic(e[0], e[1], e[2], 1.75, e[3], e[4], e[5])


func _c_arms() -> void:
	for e: Array in [["weaponrack_armed", -25.2, -18.2, 90], ["weaponrack_armed", -22.0, -25.2, 0], ["medieval/weaponrack", -16.4, -25.2, 0], ["weaponrack_armed", -12.8, -22.4, 270],
			["med_dummy", -16.6, -15.4, 200], ["med_dummy", -21.6, -21.0, 40], ["medieval/target", -13.2, -16.4, 270], ["medieval/target", -24.9, -13.1, 135],
			["med_banner", -20.4, -25.3, 0], ["med_banner", -17.6, -25.3, 0], ["med_banner", -25.3, -16.4, 90], ["med_banner", -12.7, -20.8, 270],
			["med_throne", -25.1, -25.0, 45], ["med_throne", -12.9, -25.1, 315], ["dungeon/chest", -24.8, -21.8, 90], ["dungeon/chest_gold", -13.1, -13.0, 230],
			["med_wheel", -22.6, -13.0, 180], ["tool_grindstone", -23.8, -12.8, 180], ["tool_anvil", -21.0, -12.8, 180], ["weapon_quiver", -14.5, -14.0, 0],
			["weapon_shield_round", -15.9, -20.9, 20], ["weapon_quiver", -25.4, -14.6, 90], ["dungeon/barrel_small", -14.0, -12.7, 0], ["med_candles", -15.3, -12.9, 180]]:
		P(e[0], e[1], e[2], e[3])
	var y := float(Things.CASE_FLOOR[2]) + 0.004
	P("weapon_scimitar", -18.3, -18.55, 0, y)
	P("weapon_dagger", -19.0, -18.35, 8, y)
	on(5, -16.0, -18.4, 90, "weapon_greatsword", 90.0)
	on(2, -22.6, -17.6, 90, "weapon_shield_heater")
	on(5, -22.4, -23.2, 0, "weapon_poleaxe")
	P("weapon_crossbow", -14.4, -24.0, 60, 0.905)


func _c_lost() -> void:
	for e: Array in [["halloween/ribcage", 16.2, -22.9, 40], ["halloween/skull", 20.9, -17.7, 210], ["halloween/bone_C", 17.0, -17.6, 70], ["halloween/bone_A", 19.6, -23.0, 10], ["halloween/bone_C", 15.8, -20.2, 130],
			["acre_leaf_heap", 25.0, -25.0, 0], ["acre_leaf_heap", 13.2, -20.9, 80], ["fruit_coconut_pile", 24.9, -21.2, 0], ["pokey_cactus", 13.0, -25.2, 30], ["pokey_cactus", 25.2, -12.9, 200],
			["evil_pot_gnasher", 13.0, -13.0, 45], ["furniture/cactus_medium_A", 23.4, -25.2, 0], ["furniture/cactus_medium_B", 15.6, -25.3, 0], ["pteranodon_jessique", 24.3, -15.6, 250],
			["halloween/bench", 17.0, -13.4, 180], ["fire_extinguisher", 12.5, -16.8, 90], ["tool_pickaxe", 21.9, -21.6, 30], ["tool_brush", 21.2, -22.2, 100], ["tool_trowel", 20.6, -21.6, 0], ["med_bucket", 22.5, -22.6, 0],
			["coconut", 24.2, -22.2, 0], ["snowball_bare", 12.9, -23.0, 0], ["dungeon/box_small", 25.1, -23.7, 5], ["halloween/skull", 25.1, -23.7, 160]]:
		P(e[0], e[1], e[2], e[3], 0.8 if e[0] == "halloween/skull" and e[1] > 25.0 else 0.0)
	on(2, 20.8, -25.0, 0, "potion_eye_jar")
	on(6, 25.0, -19.9, 270, "halloween/skull")
	on(0, 13.0, -17.1, 90, "fruit_coconut_green")
	var y := float(Things.CASE_FLOOR[1]) + 0.004
	P("halloween/bone_A", 14.2, -14.6, 180, y)
	P("furniture/cactus_small_A", 15.1, -14.6, 0, y)


func _c_everyday() -> void:
	var b := 25.84 - 0.55 - 0.16
	# last Tuesday's sitting room
	for e: Array in [["furniture/armchair", b - 2.3, -9.0, 330, 0.0], ["furniture/table_low", b - 2.2, -7.4, 90, 0.0], ["furniture/lamp_standing", b - 0.6, -9.2, 0, 0.0], ["furniture/book_set", b - 2.2, -7.1, 80, 0.42],
			["restaurant/bowl_small", b - 2.1, -7.8, 0, 0.42], ["furniture/pillow_A", b - 2.6, -6.1, 30, 0.0], ["flower_pot_geraniums", b - 0.45, -5.8, 0, 0.0], ["furniture/pictureframe_standing_A", b - 2.35, -8.05, 100, 0.42]]:
		P(e[0], e[1], e[2], e[3], e[4])
	# the kitchen
	for e: Array in [["restaurant/oven", b - 1.1, -1.7, 270, 0.0], ["restaurant/table_round_A_small", b - 2.6, -3.0, 0, 0.0], ["restaurant/chair_A", b - 2.7, -4.0, 0, 0.0], ["restaurant/chair_A", b - 2.7, -2.0, 180, 0.0], ["restaurant/plate_small", b - 2.6, -3.0, 0, 0.8],
			["stand_mixer", b - 0.6, -0.65, 270, 0.0], ["restaurant/pan_A", b - 1.0, -1.7, 200, 1.5]]:
		P(e[0], e[1], e[2], e[3], e[4])
	# the bedroom
	for e: Array in [["furniture/cabinet_small", b - 0.6, 1.2, 270, 0.0], ["furniture/lamp_table", b - 0.6, 1.2, 0, 0.8], ["furniture/cabinet_medium", b - 2.5, 4.1, 180, 0.0], ["furniture/chair_A", b - 2.5, 0.9, 20, 0.0], ["books", b - 2.9, 4.1, 170, 0.8],
			["pool_ducky_devil", b - 2.1, 4.1, 180, 0.8], ["plush_raccoon", b - 1.5, 2.2, 270, 0.8]]:
		P(e[0], e[1], e[2], e[3], e[4])
	# the music room
	for e: Array in [["band_harpsichord", b - 1.0, 5.95, 0, 0.0], ["furniture/chair_stool", b - 1.0, 7.0, 0, 0.0], ["band_bass", b - 0.4, 8.9, 250, 0.0], ["furniture/lamp_standing", b - 2.8, 9.1, 0, 0.0], ["bookshelf_low_plain", b - 1.8, 9.35, 180, 0.0], ["band_violin", b - 1.8, 9.35, 185, 0.92],
			["band_lute", b - 2.6, 6.9, 40, 0.0]]:
		P(e[0], e[1], e[2], e[3], e[4])
	var x := b - 0.24   # pictures on the sets' back walls
	for e: Array in [[-7.5, 4, 1, 4], [-5.9, 0, 1, 5], [-3.1, 0, 1, 1], [2.5, 2, 1, 8], [8.2, 1, 1, 6]]:
		_pic(x, e[0], 270, 1.75, e[1], e[2], e[3], false)
	# the visitors' side
	for e: Array in [["city/bench", 13.0, -6.4, 90], ["city/bench", 13.0, 6.6, 90], ["halloween/bench", 17.4, -5.0, 90], ["halloween/bench", 17.4, 5.0, 90], ["city/trash_A", 12.6, 3.4, 90], ["fire_extinguisher", 12.4, -3.0, 90],
			["flower_pot_geraniums", 12.8, -11.2, 0], ["flower_pot_geraniums", 12.8, 11.0, 0], ["med_jar", 20.6, 11.3, 0], ["bookcase_tall_plain", 14.4, -11.6, 0], ["bookcase_tall_medieval", 15.7, -11.6, 0], ["furniture/chair_C", 23.7, -11.2, 330]]:
		P(e[0], e[1], e[2], e[3])
	for e: Array in [[2, 15.4, 9.6, 180, "band_synth"], [3, 15.0, -8.8, 90, "furniture/lamp_table"], [0, 15.4, 2.6, 90, "restaurant/jar_A_large"], [1, 15.0, -2.6, 90, "sport_tricycle"], [2, 18.8, 11.2, 180, ""]]:
		on(e[0], e[1], e[2], e[3], e[4])


func _c_shop() -> void:
	var low: Array = Things.shelf_tops(1.9 * 0.8)
	var high: Array = Things.shelf_tops(1.9)
	# two islands, goods on both sides
	_goods(-20.0, 16.27, 0, low, [["plush_raccoon", "plush_raccoon", "sarge_penguin", "sarge_penguin", "plush_raccoon"], ["pool_ducky_yellow", "pool_ducky_devil", "pool_ducky_angel", "pool_ducky_yellow", "pool_ducky_devil", "pool_ducky_angel"]], 4.0)
	_goods(-20.0, 15.73, 180, low, [["sport_beachball", "sport_volleyball", "sport_basketball", "sport_beachball"], ["furniture/book_set", "furniture/book_single", "books", "furniture/book_set", ""]], 4.0)
	_goods(-20.0, 19.67, 0, low, [["winter_present_box", "winter_present_round", "", "winter_present_box"], ["sandbox_pail", "sandbox_dump_truck", "sandbox_pail", "sandbox_excavator"]], 4.0, {"scale": 0.8})
	_goods(-20.0, 19.13, 180, low, [["restaurant/jar_A_medium", "restaurant/jar_B_medium", "restaurant/jar_C_medium", "restaurant/jar_D_medium", ""], ["med_tankard", "med_tankard", "", "med_tankard", "med_tankard"]], 4.0)
	# the back wall
	_goods(-24.0, 23.5, 180, high, [["furniture/pictureframe_standing_A", "furniture/pictureframe_standing_B", "furniture/pictureframe_standing_A"], ["flower_vase_roses", "", "flower_vase_roses"], ["party_disco_ball", "fruit_coconut_brown", "snowball_small"]], 2.4)
	_goods(-21.4, 23.5, 180, high, [["halloween/skull", "halloween/skull"], ["dungeon/trunk_small_A", "dungeon/trunk_small_B", "dungeon/trunk_small_C"], ["halloween/candle_triple", "dungeon/candle", "halloween/candle_melted"]], 2.4, {"scale": 0.85})
	_goods(-18.8, 23.5, 180, high, [["furniture/pillow_A", "furniture/pillow_B", "furniture/pillow_A"], ["potion_jar_tall", "potion_vial_hex", "potion_jar_tall"], ["sport_tennis_ball", "sport_tennis_ball", "sport_pickleball", "sport_tennis_ball"]], 2.4, {"scale": 0.8})
	# the till, posters, the big ones on the floor
	P("furniture/table_medium_long", -14.4, 21.8, 90)
	P("printer_hp", -14.4, 22.4, 270, 0.81)
	P("furniture/lamp_table", -14.4, 21.1, 0, 0.81, {"scale": 0.7})
	P("furniture/chair_stool", -13.2, 21.8, 0)
	for e: Array in [["sarge_penguin", -16.8, 14.0, 200], ["plush_raccoon", -24.9, 14.6, 90], ["yard_umbrella_red", -25.3, 20.9, 0], ["yard_umbrella_blue", -25.3, 21.4, 60], ["med_apples", -13.4, 12.9, 0],
			["party_disco_ball", -17.0, 21.6, 0], ["bread_basket", -14.45, 21.75, 85], ["city/trash_A", -12.6, 13.4, 270], ["fire_extinguisher", -25.5, 18.0, 90], ["pteranodon_jessique", -16.4, 17.9, 210], ["beach_basket", -22.9, 21.7, 0], ["beach_basket", -22.9, 13.6, 90]]:
		P(e[0], e[1], e[2], e[3], 0.81 if e[0] == "bread_basket" else 0.0)
	for e: Array in [[-25.845, 16.6, 90, 1, 3, 6], [-25.845, 19.6, 90, 1, 3, 10], [-20.6, 12.155, 0, 2, 3, 0], [-19.0, 12.155, 0, 2, 3, 11]]:
		_pic(e[0], e[1], e[2], 1.75, e[3], e[4], e[5], false)


func _c_store() -> void:
	var tops: Array = Racks.rack_tops(2.64)
	_goods(15.6, 16.6, 0, tops, [["crate", "med_jar", "crate"], ["dungeon/trunk_medium_A", "", "dungeon/trunk_medium_C"], ["acre_basket", "books", "halloween/ribcage"], ["", "dungeon/box_small", ""]], 3.0)
	_goods(19.4, 16.6, 0, tops, [["dungeon/box_small", "dungeon/barrel_small", "dungeon/box_small"], ["halloween/skull", "tool_box", ""], ["", "winter_present_box", "dungeon/trunk_small_B"], ["dungeon/box_small", "", "crate"]], 3.0)
	_goods(16.0, 23.4, 180, tops, [["crate", "", "dungeon/box_small"], ["med_tankard", "furniture/lamp_table", "party_disco_ball"], ["furniture/book_set", "", "potion_jar_squat"], ["", "acre_basket", ""]], 3.0)
	_pile(["crate", "crate"], 24.9, 13.2, 3)
	_pile(["dungeon/box_large", "dungeon/box_small"], 24.9, 14.5, 12)
	_pile(["crate", "crate", "crate"], 20.0, 23.2, 2)
	_pile(["dungeon/box_small", "dungeon/box_small"], 21.2, 23.3, 9)
	for e: Array in [["crate", 13.0, 19.6, 0], ["dungeon/barrel_large", 13.2, 21.4, 0], ["barrel", 14.0, 19.0, 0], ["med_handcart", 17.6, 20.0, 80], ["tool_sawhorse", 21.6, 21.6, 10], ["town_bin", 25.2, 20.4, 270], ["tool_box", 13.0, 18.3, 90],
			["med_dummy", 20.6, 13.0, 20], ["acre_urn", 19.6, 13.1, 0], ["tool_hammer_claw", 18.9, 21.5, 30], ["weapon_shield_round", 13.1, 13.2, 40], ["dungeon/box_large", 18.2, 12.95, 5], ["trash_bag_pile", 22.9, 23.0, 200],
			["hay", 17.8, 23.3, 85], ["fire_extinguisher", 25.5, 16.2, 270], ["med_rope", 14.7, 21.3, 30], ["furniture/chair_C", 23.9, 17.4, 200], ["wheelie_bin", 25.1, 19.3, 270], ["lamp", 12.9, 17.5, 0]]:
		P(e[0], e[1], e[2], e[3])
	k.prop("painting", 17.0, 13.0, 185, 0.0, {"canvas": 4, "frame": 0, "picture": 19})   # (leaning where nobody has to look at it)
