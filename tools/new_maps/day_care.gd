# Cherub Day Care: one enormous nursery at nap time, all indoors, 44 m across and 14 m high. Writes the map file; "-- --ship" writes maps/day_care.json.
#   godot --headless --path . -s res://tools/new_maps/day_care.gd [-- --ship]
# The story: heaven ordered the nursery's furniture in size "Almighty". What came in that order (cribs, blocks, bookcases, the table and
# chairs, the train) is six times too big. What is the cherubs' own (mats, stools, toys, cakes, books) is the size it always was: that
# is what one hides as. Everybody is out in the garden: nobody is here, only their things.
# North is -z. Middle: the rug, the carousel on it, the great mobile over it; the railway goes round them. North-west the block castle, north
# the story circle and a bookcase, north-east two cribs, south-east table, second bookcase and armchair, south-west the toy chest.
# High ways: castle walls; bookcase - crib - crib; stool - chair - table - bookcase; chest - window sills. Every place is a first guess.
# Not used by the game.
extends SceneTree

const F := 0.113                 # top of the floor boards
const W := 22.0                  # the papered walls' faces
const HIGH := 14.0
const RUG := 0.037               # the rug's top over the floor (what one stands on)
const TRACK := 0.2
const BED := 3.45                # a crib's mattress, over the floor
const SHELF := [0.3, 3.39, 6.24, 9.1]
const TABLE := 3.75
const CRIB_A := Vector2(8.9, -15.7)
const CRIB_B := Vector2(17.8, -13.24)
const CASE_A := Vector2(3.0, -16.7)
const CASE_B := Vector2(20.1, 10.5)
const DESK := Vector2(11.0, 8.2)
const CHEST := Vector2(-15.0, 15.0)
const CASTLE := Vector2(-12.5, -15.4)

var k: RefCounted


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Cherub Day Care", 24.0, 12, {"time": "day", "weather": "clear", "backdrop": "none", "mood": "nap_time",
			"ceiling": 15, "ground_color": "#e9e2ee", "wall_color": "#d8c9ea"})
	k.floors = func(_x: float, _z: float) -> float: return F
	_room()
	_plaza()
	_castle()
	_circle()
	_cribs()
	_snacks()
	_reading()
	_chest()
	_windows()
	_lights()
	k.starts(Vector2(-17.4, 4.4), Vector2(17.6, -3.4))
	k.shrine(1.8, 17.2, F)   # (on the boards in the sun from the windows, clear of the railway)
	k.finished = true
	k.save("day_care")
	if "--ship" in OS.get_cmdline_user_args():
		load("res://scripts/bg_tasks.gd").finish_all()
		quit()
		return
	# the same without its ceiling and what hangs from it, for a look from above
	k.pieces = k.pieces.filter(func(p: Dictionary) -> bool: return p.get("kind", "") != "dc_mobile" and not (p.get("kind", "") == "dc_wall" and int(p.get("look", 0)) == 6)).duplicate(true)
	k.save("day_care_cut")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


# --- short hands

func piece(kind: String, look: int, x: float, z: float, yaw := 0.0, y := 0.0, more := {}) -> void:
	var d := {"look": look, "y": y, "loose": true}
	d.merge(more, true)
	k.b(kind, x, z, yaw, d)


func big(id: String, x: float, z: float, yaw: float, scale: float, y := 0.0, more := {}) -> void:   # furniture out of the "Almighty" order
	var d := {"scale": scale, "y": y, "loose": true}
	d.merge(more, true)
	k.m(id, x, z, yaw, d)


func things(list: Array, y := 0.0) -> void:   # [prop, x, z, yaw, how much higher]
	for q: Array in list:
		k.prop(q[0], q[1], q[2], q[3] if q.size() > 3 else -1.0, y + (float(q[4]) if q.size() > 4 else 0.0))


# Places given round a middle, turned: for what stands on or in a piece.
func things_at(mid: Vector2, yaw: float, list: Array, y := 0.0) -> void:
	for q: Array in list:
		var p := mid + Vector2(q[1], q[2]).rotated(-deg_to_rad(yaw))
		k.prop(q[0], p.x, p.y, fposmod(float(q[3]) + yaw, 360.0) if q.size() > 3 else -1.0, y + (float(q[4]) if q.size() > 4 else 0.0))


# --- the room itself

func _room() -> void:
	for i in 4:
		for j in 4:
			var at := Vector2(-16.5 + 11.0 * i, -16.5 + 11.0 * j)
			piece("dc_wall", 7, at.x, at.y, 0.0 if (i + j) % 2 == 0 else 180.0, -F)
			piece("dc_wall", 6, at.x, at.y, 0.0, HIGH)
	#            north (west to east)   east (north to south)   south (west to east)   west (north to south)
	var sides := [[0.0, [0, 3, 0, 0]], [270.0, [5, 4, 0, 3]], [180.0, [1, 1, 1, 0]], [90.0, [3, 0, 2, 0]]]
	for i in 4:
		for j in 4:
			var a := -16.5 + 11.0 * j
			var at: Vector2 = [Vector2(a, -W), Vector2(W, a), Vector2(a, W), Vector2(-W, a)][i]
			piece("dc_wall", sides[i][1][j], at.x, at.y, sides[i][0])
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.other({"type": "block", "pos": [sx * (W + 0.42), HIGH * 0.5 + F, sz * (W + 0.42)], "size": [0.8, HIGH + 0.8, 0.8], "color": "#f6eee0"})
	# pictures of the last outing, hung where the grown-ups can see them
	for q: Array in [["furniture/pictureframe_large_B", -W, -5.5, 90.0, 3.6], ["furniture/pictureframe_large_A", -W, 16.5, 90.0, 3.6], ["furniture/pictureframe_large_B", W, 5.5, 270.0, 3.4], ["furniture/pictureframe_large_A", -16.5, -W, 0.0, 3.6]]:
		big(q[0], q[1] + (0.12 if q[1] < -21.0 else -0.12 if q[1] > 21.0 else 0.0), q[2] + (0.12 if q[2] < -21.0 else 0.0), q[3], q[4], 6.4)
	# what one sees from the window sills: the day care stands on a cloud
	for q: Array in [["cumulus_bank", -17.0, 34.0, 175.0, 1.7, 0], ["cumulus_bank", 0.0, 37.0, 182.0, 2.0, 1], ["cumulus_bank", 16.0, 33.5, 190.0, 1.7, 2], ["cumulus_tower", -7.0, 48.0, 160.0, 1.6, 0], ["cumulus_tower", 26.0, 45.0, 200.0, 1.9, 1],
			["cumulus_tower", -30.0, 46.0, 150.0, 1.8, 1], ["cumulus_puff", -6.0, 28.5, 180.0, 1.6, 0], ["cumulus_puff", 7.0, 28.0, 170.0, 1.8, 1], ["cumulus_puff", -18.0, 28.0, 190.0, 1.7, 2]]:
		k.b(q[0], q[1], q[2], q[3], {"look": q[5], "scale": q[4], "y": -1.2, "loose": true})


# --- the middle: rug, carousel, mobile, railway

func _plaza() -> void:
	k.m("furniture/rug_oval_A", 0.0, 0.0, 0.0, {"size": [7.4, 1.4, 9.0], "loose": true})
	piece("carousel", 0, 0.0, 0.0, 0.0, RUG)
	piece("dc_mobile", 0, 0.0, 0.0, 82.0, HIGH, {"scale": 1.25})
	# the loop: 24 x 18 m over its middle line
	for x: float in [-3.0, 3.0]:
		for z: float in [-9.0, 9.0]:
			piece("dc_track", 0, x, z, 0.0 if z > 0 else 180.0)
	for z: float in [0.0]:
		piece("dc_track", 0, 12.0, z, 90.0)
		piece("dc_track", 0, -12.0, z, 270.0)
	for c: Array in [[6.0, 3.0, 0.0], [6.0, -3.0, 90.0], [-6.0, -3.0, 180.0], [-6.0, 3.0, 270.0]]:   # a corner's middle; two bends each
		for d: float in [22.5, 67.5]:
			var a: float = c[2] + d              # from +z toward +x
			var way := Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a)))
			piece("dc_track", 1, c[0] + way.x * 6.0, c[1] + way.y * 6.0, a)
	# the 3:15 to Nap Corner, waiting
	piece("dc_train", 0, 4.3, -9.0, 0.0, TRACK)
	piece("dc_train", 3, -0.95, -9.0, 0.0, TRACK)
	piece("dc_train", 1, -6.15, -8.95, 181.5, TRACK)
	piece("dc_train", 2, -1.6, 9.0, 180.0, TRACK)
	var deck := TRACK + 0.86
	things([["winter_present_box", -5.0, -9.2, 12.0], ["winter_present_round", -4.6, -8.55, 0.0], ["sarge_penguin", -6.6, -9.4, 60.0], ["plush_raccoon", -5.8, -8.6, 80.0],
		["sarge_penguin", 0.0, -8.8, 200.0], ["band_snare", -2.0, -9.1, 160.0]], deck)
	things([["winter_present_flat", -2.4, 9.15, 88.0], ["winter_present_tall", -1.3, 8.8, 20.0], ["winter_present_box", -0.4, 9.2, 200.0], ["sport_basketball", 0.15, 8.6]], deck)
	# round the carousel: games somebody left in the middle
	things([["sport_beachball", -5.4, 3.0], ["band_xylophone", -6.1, -2.4, 70.0], ["band_tambourine", -5.3, -3.3], ["plush_raccoon", 5.6, -3.3, 300.0], ["sarge_penguin", 6.2, -2.4, 290.0],
		["sandbox_dump_truck", 5.4, 3.0, 130.0], ["pool_ducky_yellow", 1.4, 5.3, 170.0], ["pool_ducky_yellow", 0.6, 5.5, 185.0], ["pool_ducky_angel", 2.2, 5.0, 165.0], ["furniture/pillow_A", -2.2, 5.2, 20.0],
		["furniture/pillow_B", -3.0, 4.6, 60.0], ["furniture/book_set", -2.4, 5.7, 200.0], ["winter_present_round", -3.2, -5.2], ["sport_basketball", 3.2, -5.2]], RUG)
	# between the rug and the rails
	things([["sport_tricycle", 9.2, 0.6, 200.0], ["sport_tricycle", 9.6, 2.2, 160.0], ["sport_tricycle", -9.3, 1.6, 20.0], ["sandbox_excavator", -8.8, -4.6, 40.0], ["winter_present_box", 8.9, -4.6, 40.0], ["beach_basket", -8.4, 5.2, 130.0],
		["furniture/chair_stool", 8.2, -5.4], ["furniture/chair_stool", 6.9, -6.4]])


# --- the north-west: a castle of blocks, still building

func block(look: int, x: float, y: float, z: float, yaw := 0.0, scale := 1.0, more := {}) -> void:
	var d := {"scale": scale}
	d.merge(more, true)
	piece("dc_block", look, x, z, yaw, y, d)


func _castle() -> void:
	var c := CASTLE
	# four towers, 6.4 m between them
	for q: Array in [[-4.2, -4.2, 3, 1], [4.2, -4.2, 2, 0], [-4.2, 4.2, 2, 2], [4.2, 4.2, 2, 3]]:
		for i in int(q[2]):
			block((int(q[3]) + i * 3) % 4, c.x + q[0], i * 2.0, c.y + q[1], [2.0, -3.0, 4.0][i] + float(q[0]) * 0.4)
	block(7, c.x - 4.75, 6.0, c.y - 4.2, 0.0, 0.5)                                     # a roof on the tallest: two ramps
	block(7, c.x - 3.65, 6.0, c.y - 4.196, 180.0, 0.5)                                 # (4 mm along, or the two share their sides' planes)
	block(5, c.x, 0.0, c.y + 4.2, 0.0, 1.0, {"size": [1.6, 1.6, 1.0]})                  # the gate, south
	for i in 3:                                                                        # west wall, a ramp up to it and one on to the tower
		block([2, 0, 1][i], c.x - 4.3, 0.0, c.y - 2.15 + i * 2.12, [1.5, -2.0, 1.0][i])
	block(7, c.x - 1.28, 0.0, c.y - 2.1, 180.0)
	block(7, c.x - 4.3, 2.0, c.y + 1.15, 270.0)
	for z: float in [-1.9, 1.9]:                                                       # east: two pillars and a lintel
		block(4, c.x + 4.2, 0.0, c.y + z)
	block(6, c.x + 4.2, 2.0, c.y, 90.0)
	block(1, c.x + 4.1, 2.5, c.y - 1.9, 12.0, 0.5)
	block(5, c.x + 0.1, 0.0, c.y - 4.2, 0.0)                                           # north: a low arch, crawl holes either side
	block(6, c.x, 2.0, c.y - 4.2, 1.0, 1.0, {"size": [1.06, 0.5, 0.8]})
	block(5, c.x - 0.2, 2.25, c.y - 4.2, 2.0, 0.7)
	# the bridge over the line
	for q: Array in [[-14.5, 0, -2.0], [-14.4, 2, 5.0], [-9.4, 3, 3.0], [-9.5, 1, -4.0]]:
		block(q[1], q[0], 0.0 if q[1] in [0, 3] else 2.0, -2.0, q[2])
	block(6, -11.95, 4.0, -2.0, 0.0, 1.0, {"size": [1.13, 1.0, 1.0]})
	block(2, -16.6, 0.0, -2.2, -6.0)
	block(7, -19.65, 0.0, -2.2, 0.0)
	block(0, -16.75, 2.0, -2.3, 20.0, 0.5)
	block(1, -7.7, 0.0, -1.4, 30.0, 0.5)
	block(3, -7.9, 0.0, -2.6, 8.0, 0.75)
	# what isn't built yet
	block(1, -20.5, 0.0, -7.6, 14.0)
	block(0, -16.4, 0.0, -5.0, -12.0)
	block(4, -19.0, 0.0, -5.0)
	block(6, -15.6, 0.0, -7.9, 8.0)
	block(3, -5.4, 0.0, -10.9, 33.0, 0.6)
	block(4, -5.6, 0.0, -13.2, 0.0)
	block(2, -20.4, 0.0, -13.2, 11.0)
	block(1, -20.3, 2.0, -13.3, 40.0, 0.5)
	things_at(c, 0.0, [["sandbox_sandcastle", 1.6, 1.2, 0.0], ["sandbox_sandcastle", 2.5, 0.2, 30.0], ["sandbox_pail", 1.0, 2.2], ["sandbox_pail", 2.6, 1.6], ["sarge_penguin", -1.2, 2.6, 170.0], ["sarge_penguin", 1.3, -1.4, 90.0],
		["sandbox_dump_truck", -2.4, 0.4, 210.0], ["winter_present_flat", 2.4, -2.4, 15.0]])
	things([["sarge_penguin", -16.7, -11.1, 180.0], ["pool_ducky_angel", -8.3, -11.2, 200.0]], 4.0)
	things([["sarge_penguin", -12.0, -11.2, 185.0]], 3.2)
	things([["plush_raccoon", -12.8, -2.0, 90.0]], 4.5)
	things([["sandbox_excavator", -18.6, -11.4, 200.0], ["sandbox_dump_truck", -19.2, -9.8, 250.0], ["sandbox_dump_truck", -14.1, -5.2, 20.0], ["sandbox_excavator", -20.6, -10.6, 90.0], ["sandbox_pail", -20.9, -4.4], ["sandbox_pail", -14.6, -9.4],
		["sport_basketball", -19.2, -16.4], ["sport_beachball", -20.3, -19.8], ["band_snare", -19.3, -18.2], ["tool_paint_red", -14.9, -3.7], ["tool_paint_white", -14.1, -3.9], ["furniture/book_set", -18.4, -13.0, 120.0],
		["sandbox_sandcastle", -20.7, -0.4], ["sport_beachball", -16.4, 0.9], ["beach_basket", -18.7, 0.4, 20.0], ["pool_ducky_yellow", -13.7, 0.8, 80.0], ["pool_ducky_yellow", -14.4, 0.9, 85.0], ["winter_present_tall", -20.8, -17.6, 10.0],
		["furniture/chair_stool", -20.2, -15.6], ["sandbox_pail", -8.4, -5.6], ["sarge_penguin", -6.9, -12.0, 120.0], ["plush_raccoon", -7.7, -6.4, 330.0]])


# --- north: story time. A ring of stools round the rocking chair, the cherubs' own shelves, music

func _circle() -> void:
	piece("dc_bookcase", 0, CASE_A.x, CASE_A.y, 90.0)
	k.m("furniture/rug_rectangle_stripes_A", -3.0, -15.6, 0.0, {"size": [2.4, 1.0, 3.4], "loose": true})
	things([["rocking_chair", -3.0, -18.0, 0.0]], 0.027)
	for i in 7:
		var a := deg_to_rad(-78.0 + i * 26.0)
		k.prop("furniture/chair_stool" if i != 2 else "furniture/pillow_B", -3.0 + sin(a) * 2.05, -16.2 + cos(a) * 2.2, rad_to_deg(a) + 180.0, 0.027)
	things([["furniture/book_set", -2.1, -18.3, 340.0], ["plush_raccoon", -3.9, -17.7, 40.0]], 0.027)
	things([["bookshelf_low_holy", 0.9, -20.7, 0.0], ["bookshelf_low_holy", -0.9, -20.9, 0.0], ["bookshelf_low_holy", 0.95, -12.6, 270.0], ["furniture/lamp_table", 1.0, -18.9, 0.0],
		["band_xylophone", -6.2, -16.8, 80.0], ["band_snare", -6.4, -15.4, 60.0], ["band_tambourine", -5.6, -17.9], ["furniture/table_small", -0.4, -12.9, 5.0], ["honey_pot", -2.0, -12.2, 0.0], ["furniture/chair_stool", -1.3, -12.5],
		["winter_present_tall", 1.0, -14.3]])
	# in the case: on its foot, its shelves and its top (its own +x is north here)
	things_at(CASE_A, 90.0, [["winter_present_round", -0.4, 0.2, 0.0, 0.5], ["sarge_penguin", 2.95, 0.5, 0.0]], SHELF[0])
	things_at(CASE_A, 90.0, [["plush_raccoon", -1.0, 0.6, 10.0], ["pool_ducky_yellow", -1.0, -0.4, 180.0]], SHELF[1])
	things_at(CASE_A, 90.0, [["winter_present_box", -2.2, 0.4, 0.0], ["furniture/book_set", 0.5, 0.6, 0.0], ["honey_pot", -0.6, -0.5, 0.0]], SHELF[2])
	things_at(CASE_A, 90.0, [["sport_beachball", 0.2, 0.0, 0.0], ["winter_present_box", 2.6, 0.3, 20.0], ["plush_raccoon", 3.3, 0.4, 0.0]], SHELF[3])


# --- north-east: two cribs side by side, the moon asleep in its socket

func _cribs() -> void:
	piece("dc_crib", 0, CRIB_A.x, CRIB_A.y, 270.0)
	piece("dc_crib", 1, CRIB_B.x, CRIB_B.y, 270.0)
	block(6, 4.9, BED, CRIB_A.y - 2.05, 0.0, 1.0, {"size": [0.5, 0.5, 0.5]})          # shelf to crib, crib to crib
	block(6, 13.35, BED, CRIB_A.y + 0.41, 0.0, 1.0, {"size": [0.78, 0.5, 0.5]})
	# steps up beside the lane: a block on its own, one on another
	block(3, 13.3, 0.0, -17.35, 4.0)
	block(0, 13.3, 2.0, -17.0, -14.0, 0.5)
	block(1, 13.2, 0.0, -19.2, 30.0, 0.5)
	k.other({"type": "bouncy", "pos": [13.3, F, -11.2], "rot": [0, 0, 0], "look": 5})
	# (two more, Dec 25: out over the battlements from the castle's yard, and into the toy chest or up to the window sills)
	k.other({"type": "bouncy", "pos": [-12.8, F, -14.9], "rot": [0, 0, 0], "look": 5})
	k.other({"type": "bouncy", "pos": [-10.3, F, 13.6], "rot": [0, 0, 0], "look": 5})
	# under the first: the nap mats, made up
	var mats := ["pool_mattress_blue", "pool_mattress_rainbow", "pool_mattress_lime"]
	for i in 4:
		for s: int in [-1, 1]:
			var x := CRIB_A.x + s * 1.55
			var z := -19.6 + i * 2.35
			if i == 2 and s == 1:
				continue
			k.prop(mats[(i * 2 + s + 1) % 3], x, z, 90.0 + (3.0 if i % 2 else -4.0) * s)
			k.prop(["furniture/pillow_A", "furniture/pillow_B"][i % 2], x + s * 0.62, z, 90.0, 0.118)
	things([["plush_raccoon", 9.7, -20.5, 200.0], ["sarge_penguin", 8.0, -16.2, 80.0], ["furniture/lamp_table", 8.9, -13.2, 0.0], ["furniture/book_set", 10.5, -14.4, 250.0], ["pool_ducky_angel", 7.6, -11.4, 160.0]])
	# under the second: where the presents are hidden
	things([["winter_present_box", 16.2, -17.4, 8.0], ["winter_present_flat", 17.3, -17.6, 95.0], ["winter_present_tall", 18.3, -17.2, 0.0], ["winter_present_round", 19.4, -17.0, 0.0], ["winter_present_box", 19.5, -15.2, 30.0],
		["winter_present_flat", 16.0, -13.0, 80.0], ["beach_basket", 17.6, -12.0, 10.0], ["beach_basket", 19.6, -10.4, 280.0], ["sport_tricycle", 16.6, -9.6, 215.0], ["furniture/book_set", 18.0, -14.4, 40.0]])
	# in them
	things_at(CRIB_A, 270.0, [["plush_raccoon", -3.2, 1.9, 30.0], ["sarge_penguin", -1.3, -1.4, 60.0], ["pool_ducky_yellow", -0.6, 1.0, 120.0], ["sport_beachball", 0.0, -0.4, 0.0]], BED)
	things_at(CRIB_B, 270.0, [["plush_raccoon", -1.5, 1.6, 40.0], ["winter_present_box", -1.2, -1.5, 15.0], ["band_snare", -0.4, 0.4, 0.0], ["sport_basketball", -3.4, -2.0, 0.0]], BED)
	# the corner behind, and in front of the moon
	things([["rocking_chair", 19.3, -20.4, 200.0], ["furniture/table_small", 17.9, -20.7, 0.0], ["honey_pot", 16.4, -20.8, 0.0], ["furniture/pillow_A", 20.7, -19.4, 30.0], ["bookshelf_low_holy", 14.2, -21.2, 0.0],
		["rocking_chair", 20.0, -7.0, 250.0], ["bookshelf_low_holy", 21.3, -1.6, 270.0], ["furniture/table_small", 20.9, -2.9, 0.0], ["furniture/pillow_B", 20.4, -4.2, 70.0], ["plush_raccoon", 15.0, -6.2, 220.0], ["winter_present_tall", 14.9, -2.0, 0.0],
		["sarge_penguin", 14.6, -7.6, 200.0], ["furniture/chair_stool", 15.4, -0.2]])


# --- south-east: snack time on the big table, the den under it

func _snacks() -> void:
	big("furniture/table_medium", DESK.x, DESK.y, 0.0, 5.0)
	big("furniture/chair_A", DESK.x + 0.4, 13.7, 180.0, 5.0)
	big("furniture/chair_stool", 7.4, 14.2, 0.0, 5.0)
	big("furniture/chair_A", 6.0, 5.0, 80.0, 5.0)
	block(2, 5.0, 0.0, 15.2, 20.0, 0.5)
	block(1, DESK.x + 1.0, 2.3, 13.0, 15.0, 0.38)
	# the tea party: the cherubs' own low table on top of the big one
	things([["furniture/table_low", 11.0, 7.4, 0.0], ["furniture/chair_stool", 10.4, 8.6, 0.0], ["plush_raccoon", 11.6, 8.6, 180.0], ["sarge_penguin", 11.7, 6.3, 0.0], ["furniture/chair_stool", 10.4, 6.3, 0.0], ["cake_layer", 8.4, 6.0, 0.0],
		["cupcake_giant", 13.7, 5.6, 0.0], ["cupcake_giant", 8.6, 10.2, 0.0], ["cupcake_giant", 13.0, 10.0, 0.0], ["honey_pot", 13.6, 8.0, 0.0], ["fruit_bowl", 9.0, 8.0, 0.0], ["bakery_macarons", 12.4, 5.2, 0.0], ["furniture/chair_stool", 9.4, 5.0, 0.0]], TABLE)
	# under it: a den
	k.m("furniture/rug_oval_B", 13.0, 9.9, 90.0, {"size": [1.3, 1.0, 1.6], "loose": true})
	things([["furniture/pillow_A", 13.2, 9.0, 10.0], ["furniture/pillow_B", 13.3, 10.8, 40.0], ["furniture/book_set", 12.5, 10.0, 80.0], ["furniture/lamp_table", 9.6, 10.9, 0.0]], 0.03)
	things([["furniture/table_small", 8.6, 5.3, 0.0], ["bakery_macarons", 9.6, 5.8, 0.0], ["furniture/chair_stool", 7.9, 6.4, 0.0], ["fruit_bowl", 14.9, 6.0, 0.0], ["cupcake_giant", 16.0, 4.6, 0.0], ["honey_pot", 16.4, 7.4, 0.0], ["furniture/chair_stool", 15.4, 8.8, 0.0],
		["furniture/table_small", 17.2, 1.6, 0.0], ["cake_layer", 18.3, 2.0, 0.0]])


# --- south-east corner: somebody's reading chair

func _reading() -> void:
	piece("dc_bookcase", 1, CASE_B.x, CASE_B.y, 270.0)
	piece("dc_block", 6, 16.75, 11.45, 0.0, TABLE - 0.12, {"rot": [0, 0, -3.9], "size": [1.0, 0.6, 0.6]})   # table to shelf
	big("furniture/armchair_pillows", 15.4, 17.2, 200.0, 4.6)
	big("furniture/lamp_standing", 10.3, 19.2, 0.0, 6.0, 0.0, {"color": "#fff0d4"})
	things_at(CASE_B, 270.0, [["sport_beachball", 0.5, 0.4, 0.0], ["sarge_penguin", 2.9, 0.4, 0.0]], SHELF[0])
	things_at(CASE_B, 270.0, [["pool_ducky_angel", -1.0, 0.5, 0.0], ["winter_present_flat", -0.9, -0.5, 0.0]], SHELF[1])
	things_at(CASE_B, 270.0, [["band_snare", -2.2, 0.3, 0.0], ["plush_raccoon", 0.4, 0.5, 0.0]], SHELF[2])
	things_at(CASE_B, 270.0, [["winter_present_tall", 0.4, 0.2, 0.0], ["furniture/book_set", 2.8, 0.4, 20.0]], SHELF[3])
	things([["furniture/book_set", 13.2, 16.6, 200.0], ["furniture/pillow_B", 12.7, 17.6, 110.0], ["furniture/lamp_table", 20.8, 20.8, 0.0], ["winter_present_round", 19.9, 21.1, 0.0], ["beach_basket", 21.2, 17.0, 270.0], ["furniture/chair_stool", 13.9, 20.9, 0.0],
		["sport_beachball", 8.0, 20.9, 0.0], ["bookshelf_low_holy", 12.4, 21.3, 180.0], ["sarge_penguin", 20.4, 16.2, 250.0]])


# --- south-west: the toy chest, and what came out of it

func _chest() -> void:
	piece("dc_toy_chest", 0, CHEST.x, CHEST.y, 135.0)
	things_at(CHEST, 135.0, [["sport_beachball", -3.4, -1.6, 0.0], ["sport_basketball", -2.5, -1.9, 0.0], ["plush_raccoon", -0.6, -1.9, 0.0], ["sarge_penguin", 0.6, -1.7, 0.0], ["band_xylophone", 3.2, -1.6, 0.0], ["sandbox_dump_truck", 0.2, 0.6, 60.0],
		["pool_ducky_yellow", 1.5, -2.0, 0.0], ["winter_present_box", -3.5, 1.2, 0.0], ["sport_beachball", 3.6, 0.8, 0.0]], 0.79)
	# steps up its side
	block(3, -8.4, 0.0, 18.4, 40.0)
	block(1, -6.7, 0.0, 17.6, 15.0, 0.5)
	block(0, -8.7, 2.0, 18.6, 62.0, 0.42)
	block(2, -20.3, 0.0, 9.9, 9.0)
	block(3, -18.6, 0.0, 9.2, -20.0, 0.5)
	block(5, -4.6, 0.0, 13.6, 62.0, 0.75)
	things([["sport_basketball", -9.6, 10.6, 0.0], ["sport_beachball", -11.6, 7.4, 0.0], ["plush_raccoon", -8.6, 13.4, 140.0], ["sandbox_excavator", -10.8, 12.2, 100.0], ["band_tambourine", -9.4, 14.6, 0.0], ["pool_ducky_angel", -13.0, 9.9, 60.0],
		["sandbox_dump_truck", -14.6, 8.4, 330.0], ["winter_present_round", -16.6, 7.2, 0.0], ["sport_tricycle", -19.6, 7.0, 120.0], ["band_snare", -7.4, 11.2, 0.0], ["sarge_penguin", -20.8, 12.0, 90.0], ["sport_beachball", -20.8, 20.8, 0.0],
		["furniture/pillow_A", -18.6, 19.8, 45.0], ["honey_pot", -19.9, 18.6, 0.0], ["beach_basket", -20.6, 2.0, 90.0], ["furniture/chair_stool", -20.8, 8.4, 0.0], ["bookshelf_low_holy", -21.25, 0.8, 90.0]])


# --- the south side: the sun, paint and pots on the sills, a slide of their own

func _windows() -> void:
	piece("slide", 0, 1.0, 14.0, 300.0)
	things([["tool_paint_red", -3.6, 18.4, 0.0], ["tool_paint_white", -2.9, 18.9, 0.0], ["tool_paint_white", -4.6, 19.3, 0.0], ["tool_paint_red", 0.3, 19.4, 0.0], ["furniture/chair_stool", -3.7, 19.6, 0.0], ["furniture/chair_stool", -1.6, 18.6, 0.0],
		["furniture/table_low", -2.4, 20.6, 0.0], ["furniture/chair_stool", 2.6, 20.2, 0.0], ["furniture/table_small", 4.0, 20.7, 0.0], ["fruit_bowl", 5.4, 20.6, 0.0], ["sandbox_pail", -1.0, 12.2, 0.0], ["sandbox_sandcastle", -2.2, 11.6, 0.0],
		["sandbox_pail", 3.6, 11.9, 0.0], ["pool_ducky_yellow", 4.2, 17.4, 30.0], ["sport_tricycle", -6.2, 20.6, 100.0]])
	for x: float in [-16.5, -5.5, 5.5]:   # flower pots in the sun, 5.4 m up
		for q: Array in [["flower_pot_geraniums", -2.6], ["flower_bucket_tulips", -1.2], ["flower_pot_geraniums", 2.5]]:
			k.prop(q[0], x + q[1], 21.25, 180.0, 5.4)
	k.prop("plush_raccoon", -4.6, 21.2, 180.0, 5.4)
	k.prop("sarge_penguin", 6.4, 21.2, 170.0, 5.4)
	# the mouse holes' lodgers
	things([["furniture/pillow_A", -5.3, -22.5, 90.0], ["pool_ducky_yellow", -5.9, -22.6, 0.0], ["furniture/book_set", -22.6, -16.4, 90.0], ["pool_ducky_angel", 22.6, 16.4, 0.0]])


# --- light: the sun does most of it (map_moods.gd, "nap_time"); the moon in its socket, the reading lamp, small ones where it is dark

func _lights() -> void:
	k.other({"type": "light", "pos": [20.2, 3.4, -5.6], "color": "#ffd79a", "range": 13.0, "energy": 2.6, "always": true, "power": 1})
	k.other({"type": "light", "pos": [13.3, 1.9, -20.0], "color": "#b9a2ff", "range": 10.0, "energy": 1.3, "always": true, "power": 1})
	piece("power_lever_floor_medieval", 3, 21.2, -8.2, 270.0, 0.0, {"power": 1})
	k.light(10.3, 9.6, 19.2, "#ffd9a0", 13.0, 2.4)
	piece("light_string", 1, 11.0, 11.55, 0.0, 2.6)
	k.light(11.6, 2.2, 9.6, "#ffcf8e", 7.0, 1.2)
	k.light(8.9, 1.9, -16.6, "#ffcfa8", 8.0, 0.8)
	k.light(17.8, 1.9, -13.4, "#cbb6ff", 8.0, 0.8)
	for q: Array in [[-5.5, -22.9], [-22.9, -16.5], [22.9, 16.5]]:
		k.light(q[0], 1.3, q[1], "#ffbf73", 4.0, 0.9)
