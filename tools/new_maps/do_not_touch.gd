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
var gaps := []                   # openings: [along x?, the line, its middle on it, how wide the piece is, "opening" / "hatch" / "vent"]
var Room: GDScript = load("res://scripts/museum_room.gd")
var Things: GDScript = load("res://scripts/museum_things.gd")


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Do Not Touch", 26.6, 6, {"time": "dusk", "weather": "clear", "backdrop": "none", "mood": "closing_time",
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
	for p: Vector2 in Room.ceiling_lamps(x1 - x0, z1 - z0, maxi(top, 0)):
		k.light(mid.x + p.x, F + h - 0.35, mid.y + p.y, color, lamps[0], lamps[1])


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
	_shell(-26, -26, -12, -12, 5.0, ARMS, SPOTS, WARM, [7.5, 1.7])
	_shell(-12, -26, 12, -12, 5.0, MODERN, SKY, PALE, [7.5, 1.25])
	_shell(12, -26, 26, -12, 5.0, LOST, SPOTS, WARM, [7.0, 1.4])
	_shell(-26, -12, -12, 12, 5.0, PAINT, SKY, WARM, [8.0, 1.3])
	_shell(12, -12, 26, 12, 5.0, HOME, SPOTS, WARM, [7.5, 1.5])
	_shell(-26, 12, -12, 24, 4.0, HOME, SKY, WARM, [7.5, 1.6])
	_shell(-12, 12, 12, 24, 6.0, HALL, COFFER, WARM, [9.0, 1.5])
	_shell(12, 12, 26, 24, 4.0, STORE, -1, "#ffe2b8", [7.0, 1.2])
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
	_boards(12, -12, 14, 24, "dungeon/floor_wood_large", 0)
	_boards(-26, 12, 14, 12, "dungeon/floor_wood_small", 0)


# Boards from (x0, z0): whole tiles scaled to fill it.
func _boards(x0: float, z0: float, w: float, d: float, id: String, look: int) -> void:
	var s := 1.5 if "small" in id else 3.0
	var nx := roundi(w / s)
	var nz := roundi(d / s)
	var kx := w / (nx * s)
	var kz := d / (nz * s)
	var p := {"type": "model", "model": id, "pos": [snappedf(x0 + s * kx * 0.5, 0.0001), snappedf(F - 0.113, 0.001), snappedf(z0 + s * kz * 0.5, 0.0001)], "repeat": nx, "repeat2": nz}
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
	k.light(0, 9.5, 0, DUSK, 17.0, 2.4)
	for x: float in [-4.5, 4.5]:
		k.light(x, 6.6, 4.5, WARM, 8.5, 2.6)
	for a: Array in [[-10.5, -10.5], [10.5, -10.5], [-10.5, 10.5], [10.5, 10.5], [-10.5, 0.0], [10.5, 0.0]]:
		k.light(a[0], F + 3.3, a[1], WARM, 5.0, 1.3)
		k.light(a[0], UP + 2.6, a[1], WARM, 5.0, 0.9)
	rope(-5.6, 3.6, 5.6, 3.6)
	rope(-5.6, -2.4, 5.6, -2.4)
	B("mu_sign", 0, 11.8, 180, {"look": 0, "y": 4.25 + 0.4})
	# urns and busts' places along the walls, some empty
	for e: Array in [[-10.9, -6.0, 90, "acre_urn"], [-10.9, 6.0, 90, ""], [10.9, -6.0, 270, ""], [10.9, 6.0, 270, "acre_urn"], [-7.0, 11.0, 180, "med_jar"], [7.0, 11.0, 180, ""]]:
		on(3 if e[3] != "acre_urn" else 1, e[0], e[1], e[2], e[3])


# --- the front of the house

func _front_hall() -> void:
	B("mu_doors", 0, 23.83, 180, {"look": 0})
	B("mu_desk", 6.6, 18.6, 180)
	B("power_button_modern", 5.1, 18.0, 180, {"y": 1.1, "power": 9})
	k.starts(Vector2(-1.0, 20.4), Vector2(21.5, 19.0))
	# the queue to the desk
	rope(1.2, 16.4, 8.8, 16.4)
	rope(1.2, 14.9, 6.8, 14.9)
	# the alarm: red lamps in every room, all of them on the button, and nothing else ever sets it off
	for a: Array in [[0.0, 5.2, 13.2], [0.0, 7.0, 0.0], [-19.0, 4.4, 0.0], [19.0, 4.4, 0.0], [0.0, 4.4, -19.0], [-19.0, 4.4, -19.0], [19.0, 4.4, -19.0], [-19.0, 3.4, 18.0], [19.0, 3.4, 18.0]]:
		k.pieces.append({"type": "light", "pos": k._at(a[0], a[1], a[2]), "color": "#ff2a1c", "range": 9.0, "energy": 3.2, "always": true, "power": 9, "power_start": "off", "flicker": 6.0})
	B("mu_sign", 6.6, 23.8, 180, {"look": 9, "y": 2.7})
	B("mu_sign", -6.6, 23.8, 180, {"look": 1, "y": 2.7})
	for x: float in [-9.0, -4.6]:
		S("city/bench", x, 22.6, 180)
	on(1, -8.4, 14.6, 0, "acre_urn")


func _modern() -> void:
	# white blocks in a loose grid round the shrine; plain things, taken very seriously
	for e: Array in [[1, -8.0, -22.5, "restaurant/chair_A"], [0, -4.5, -23.4, "med_bucket"], [0, 4.5, -23.4, "fruit_bananas_yellow"], [1, 8.0, -22.5, "furniture/chair_stool"],
			[1, -8.0, -15.6, "med_bucket"], [0, 8.4, -15.2, ""], [6, -4.6, -14.4, "town_bin"], [4, 5.4, -14.9, "fire_extinguisher"]]:
		on(e[0], e[1], e[2], 0.0 if e[2] < -19.0 else 180.0, e[3])
	k.pieces.append({"type": "light", "pos": [0, 3.6, -19], "color": PALE, "range": 5.0, "energy": 1.4, "always": true})


func _arms() -> void:
	for e: Array in [[2, -23.6, -14.6, "med_dummy"], [5, -19.0, -24.6, "weapon_halberd"], [2, -14.4, -24.0, ""]]:
		on(e[0], e[1], e[2], 90.0 if e[1] < -20.0 else 0.0, e[3])
	B("mu_case", -19.0, -18.6, 0, {"look": 2})
	S("weapon_longsword", -19.6, -18.6, 0, float(Things.CASE_FLOOR[2]) + 0.004)
	for z: float in [-23.0, -20.6]:
		S("medieval/weaponrack", -25.2, z, 90)
	S("medieval/target", -13.2, -14.4, 270)


func _lost() -> void:
	B("bone_spine", 18.2, -20.0, 20, {"size": [0.62, 0.62, 0.62]})
	for e: Array in [[1, 14.4, -24.0, "halloween/skull"], [0, 23.6, -24.4, "halloween/ribcage"], [5, 22.8, -13.8, "halloween/bone_C"], [1, 24.0, -18.0, ""]]:
		on(e[0], e[1], e[2], 0.0 if e[2] < -19.0 else 180.0, e[3])
	B("mu_case", 14.6, -14.6, 180, {"look": 1})


func _paintings() -> void:
	# benches down the middle; a wall across, open at both ends, so the gallery has no straight view from end to end
	for z: float in [-5.0, 5.0]:
		_panel(-19.0, z, 6.0, PAINT)
	for z: float in [-8.6, 0.0, 8.6]:
		S("halloween/bench", -19.0, z, 0)
	for z: float in [-9.0, -4.5, 4.5, 9.0]:
		k.light(-24.2, F + 3.2, z, WARM, 3.6, 1.5)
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
		k.light(back - 1.8, F + 2.5, z, WARM, 4.2, 1.5)
		rope(back - 3.9, z - 1.9, back - 3.9, z + 0.6)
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
	B("mu_sign", -11.8, 15.5, 90, {"look": 3, "y": 3.2})


func _store() -> void:
	B("mu_doors", 25.83, 18.0, 270, {"look": 1})
	# racks in two rows, so that nobody sees across from door to door
	for x: float in [15.6, 19.4]:
		B("wd_rack", x, 16.6, 0, {"look": 0})
	B("wd_rack", 16.0, 23.4, 180, {"look": 0})
	# the crate tunnel to the hatch: big crates either side and across the top
	for z: float in [13.2, 14.7]:
		for sg: float in [-1.0, 1.0]:
			_block(22.5 + sg * 1.3, F + 0.75, z, 1.45, 1.5, 1.44, "#8a6238")
		_block(22.5, F + 1.5 + 0.08, z, 2.6, 0.16, 1.44, "#77522e")
	S("crate", 24.9, 22.8, 4)
	S("crate", 24.9, 21.7, 90)
	S("barrel", 13.2, 23.0, 0)
