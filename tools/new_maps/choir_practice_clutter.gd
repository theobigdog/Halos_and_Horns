# What stands about in Choir Practice (choir_practice.gd puts it in): small furniture, and what to hide as. Heaven's choir is on its
# ten-minute break, so everything stands as it was left: chairs pushed back from their stands, cases open the wrong way round, tea
# everywhere. The props room is the one room where everything really is a prop.
# Every place is a first guess. Not used by the game.
extends RefCounted

const UP := 5.6
const TABLE := 0.754             # tables and cabinets of the furniture sets
const FORM := 0.379              # plain bench, low table
const SHELF := 1.04              # the low bookshelf's top

var m: Object                    # the generator, for its A (a piece at a height), B (a piece on the floor) and P (a prop)
var k: RefCounted                # its kit
var Pictures: GDScript = load("res://scripts/paintings.gd")
var Racks: GDScript = load("res://scripts/well_done_shapes.gd")


func _init(generator: Object) -> void:
	m = generator
	k = m.k


func all() -> void:
	_house()
	_balcony()
	_stage()
	_pit()
	_trap_room()
	_wings()
	_lofts()
	_foyer()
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


# A group: each [what, x, z, yaw] or [what, x, z, yaw, y] or [what, x, z, yaw, y, how large]; y over the floor there, or over `base` (a height in the world).
func _group(them: Array, base := -1.0) -> void:
	for e: Array in them:
		var y := float(e[4]) if e.size() > 4 else 0.0
		m.P(e[0], e[1], e[2], fposmod(e[3], 360.0), y + (base - k.floor_at(e[1], e[2]) if base >= 0.0 else 0.0), {"scale": e[5]} if e.size() > 5 else {})


# The yaw that looks from one place to another.
func _to(x: float, z: float, tx: float, tz: float) -> float:
	return fposmod(rad_to_deg(atan2(tx - x, tz - z)), 360.0)


# One on another.
func _pile(ids: Array, x: float, z: float, yaw: float, y := 0.0) -> void:
	for i in ids.size():
		m.P(ids[i], x, z, fposmod(yaw + [0.0, 7.0, -5.0, 11.0][i % 4], 360.0), snappedf(y, 0.001))
		y += k.size_of(ids[i]).y + 0.004


# A singer's or a player's place: a chair looking at (tx, tz), its stand before it. `off`: how far the chair was pushed round when its
# angel got up for tea; no stand if `stand` is 0.
func _place(x: float, z: float, tx: float, tz: float, off := 0.0, stand := 0.78, base := -1.0) -> void:
	var yaw := _to(x, z, tx, tz)
	var to := Vector2(tx - x, tz - z).normalized()
	_group([["choir_chair", x, z, yaw + off]], base)
	if stand > 0.0:
		_group([["choir_music_stand", x + to.x * stand, z + to.y * stand, yaw + 180.0]], base)


# A picture on a wall: (x, z) on the wall's face, its middle `up` over the floor.
func _pic(x: float, z: float, yaw: float, up: float, canvas: int, frame: int, picture: int) -> void:
	var s: Vector3 = Pictures.outer(canvas, frame)
	var at := Vector2(x, z) + Vector2(0, s.z * 0.5 + 0.012).rotated(-deg_to_rad(yaw))
	m.P("painting", at.x, at.y, yaw, up - s.y * 0.5, {"canvas": canvas, "frame": frame, "picture": picture})


# A storage rack (3 m, four shelves) and its load: rows from the bottom, [left bay, right bay]; a bay holds nothing, one thing or two
# ("this+that"); "skull*0.8": that much of its size.
func _rack(x: float, z: float, yaw: float, rows: Array) -> void:
	m.B("wd_rack", x, z, yaw, {"look": 0})
	var tops: Array = Racks.rack_tops(2.64)
	for i in rows.size():
		for bay in 2:
			var ids: PackedStringArray = str(rows[i][bay]).split("+", false)
			for j in ids.size():
				var id: String = ids[j].get_slice("*", 0)
				var at := Vector2(-0.74 + 1.48 * bay + (0.0 if ids.size() == 1 else -0.33 + 0.66 * j), 0.01 * ((i + j) % 3 - 1)).rotated(-deg_to_rad(yaw))
				m.P(id, x + at.x, z + at.y, fposmod(yaw + [0.0, 3.0, -2.0][(i + j + bay) % 3], 360.0), float(tops[i]) + 0.005, {"scale": float(ids[j].get_slice("*", 1))} if "*" in ids[j] else {})


# --- the house, its balcony, the stage

func _house() -> void:
	_group([
		# under the balcony, west: three chairs for those who only came to listen, long ago
		["choir_chair", -17.45, 6.3, 90], ["choir_chair", -17.4, 7.1, 78], ["choir_chair", -17.45, 7.95, 90], ["choir_hat_box", -17.3, 8.75, 0],
		# east: a double bass that would not fit in the pit, its case, and somebody's supper
		["band_bass", 17.5, 6.2, 270], ["choir_case", 17.5, 7.2, 268], ["choir_chair", 17.4, 8.2, 285], ["bread_basket", 17.0, 9.05, 12],
		# at the back: programs on two low shelves, flowers beside them
		["bookshelf_low_holy", -7.4, 15.6, 180], ["bookshelf_low_holy", 7.4, 15.6, 180],
		["flower_pot_geraniums", -5.9, 15.5, 0, 0.0, 1.6], ["flower_pot_geraniums", 5.9, 15.5, 70, 0.0, 1.6],
		# in the corners by the organ
		["med_candles", -17.4, -1.35, 40], ["choir_case", -16.5, -1.6, 4], ["med_candles", 17.4, -1.35, 320], ["choir_harp", 16.2, -1.4, 340],
		# down at the rail, for the singer with the solo
		["flower_bucket_tulips", 2.4, 3.6, 0],
	])


func _balcony() -> void:
	# the boxes: two chairs each, turned to the stage, as far as anybody still looks
	for sg: float in [-1.0, 1.0]:
		for e: Array in [[-0.9, 0.0], [0.35, 24.0], [2.2, -8.0], [3.5, 0.0], [5.4, 0.0], [6.7, 40.0]]:
			if sg > 0.0 and e[0] in [0.35, 5.4]:
				continue
			_group([["choir_chair", sg * 15.8, e[0], _to(sg * 15.8, e[0], sg * 2.0, -9.0) + float(e[1]) * sg]], UP)
	_group([
		["med_tankard", 15.7, 0.4, 200], ["rocking_chair", 16.0, 5.5, 215], ["choir_case", -8.0, 15.5, 175], ["choir_hat_box", 16.2, 2.9, 0],
		# at the back, over the doors: the standing room, with a bench by now
		["halloween/bench", -3.2, 15.4, 180], ["halloween/bench", 3.2, 15.4, 180], ["choir_chair", 0.7, 15.4, 172], ["choir_music_stand", -0.6, 15.4, 170],
		["med_candles", -6.6, 15.5, 0], ["med_candles", 6.6, 15.5, 0], ["bread_basket", -5.5, 15.4, 20], ["books", 5.3, 15.5, 70],
	], UP)


func _stage() -> void:
	# painted scenery, half put up: the sea along the back, a cloud and the moon waiting either side
	m.B("choir_scene", 0.0, -13.35, 0, {"look": 1})
	m.B("choir_scene", -7.9, -8.55, 32, {"look": 0})
	m.B("choir_scene", 7.9, -8.55, 328, {"look": 2})
	# the choir's places, two bows round the conductor
	for e: Array in [[-70.0, 0.0], [-46.0, 0.0], [-24.0, 30.0], [24.0, 0.0], [46.0, -18.0], [70.0, 0.0]]:
		var a := deg_to_rad(e[0])
		_place(sin(a) * 4.3, -5.2 - cos(a) * 4.3, 0.0, -5.6, e[1])
	for e: Array in [[-52.0, 0.0], [-33.0, -35.0], [-11.0, 0.0], [11.0, 0.0], [33.0, 0.0], [52.0, 150.0]]:
		var a := deg_to_rad(e[0])
		_place(sin(a) * 6.1, -5.2 - cos(a) * 6.1, 0.0, -5.6, e[1], 0.8 if e[0] != 52.0 else 0.0)
	_group([
		["med_lectern", 0.0, -5.75, 0],                                           # the conductor, who faces them
		["choir_harp", -7.0, -5.2, 60], ["dungeon/stool", -7.75, -5.35, 0],
		["band_organ", 6.9, -5.3, 300],                                           # (gives the note; the Great Organ is too much for that)
		# behind them what makes the thunder
		["band_bassdrum", -1.9, -12.2, 0], ["band_xylophone", 1.8, -12.25, 0], ["band_snare", -0.6, -12.3, 10],
		# the break
		["med_tankard", 1.5, -7.0, 30], ["med_tankard", -4.2, -9.2, 200], ["bread_basket", 2.3, -11.2, 24], ["choir_hat_box", -3.2, -11.3, 0], ["books", -1.2, -6.4, 50],
		["med_bucket", 8.6, -6.2, 0],
	])


func _pit() -> void:
	# the players' places round their own conductor, who stands with his back to the house
	for e: Array in [[-4.6, 1.5, 0.0], [-3.3, 0.55, -25.0], [-1.7, 0.0, 0.0], [1.7, 0.0, 0.0], [3.3, 0.55, 0.0], [4.6, 1.5, 60.0]]:
		_place(e[0], e[1], 0.0, 2.5, e[2], 0.75, m.PIT)
	_group([
		["choir_music_stand", 0.0, 2.35, 0], ["halloween/bench", 0.0, 1.55, 0],
		["band_violin", -4.1, 0.6, 30], ["band_violin", 2.45, -0.5, 200], ["band_violin", 5.35, 1.0, 80],
		["band_trumpet", -2.6, -0.4, 15], ["band_tuba", 6.3, 0.2, 300], ["band_bass", 8.4, -1.3, 285], ["band_accordion", 6.0, 2.2, 230],
		["band_snare", 7.4, 1.4, 270], ["band_bassdrum", 8.2, 0.4, 270],
		["choir_case", 8.6, 2.5, 235], ["choir_case", 2.6, -1.72, 0], ["choir_case", -2.5, -1.75, 0], ["med_tankard", 6.9, -1.6, 0], ["choir_chair", 7.35, -0.9, 290],
	], m.PIT)


func _trap_room() -> void:
	_group([
		# what comes up through the star, and what it lands on when it goes down again
		["flour_sack", -1.05, -8.3, 20], ["flour_sack", 1.1, -7.5, 100],
		["halloween/coffin", -4.9, -8.6, 80], ["med_scarecrow", 4.6, -9.6, 215],
		# ropes and weights
		["med_rope", -7.9, -5.0, 0], ["med_sack", -8.4, -6.1, 95], ["med_sack", -8.4, -6.8, 80], ["med_sack", -7.8, -6.45, 120], ["med_rope", 8.2, -9.4, 60],
		# the carpenter's corner
		["med_workbench", 7.9, -5.2, 270], ["tool_box_medieval", 7.9, -5.3, 265, 0.905], ["tool_sawhorse", 6.3, -4.2, 20],
		["crate", -8.3, -9.5, 0], ["crate", -8.35, -8.45, 4], ["dungeon/barrel_small", 8.35, -7.3, 0], ["barrel", 1.5, -13.3, 0], ["barrel", 2.6, -13.35, 0],
		["dungeon/trunk_large_B", -1.6, -13.3, 0], ["halloween/lantern_standing", 2.5, -3.0, 0], ["halloween/lantern_standing", -2.5, -3.0, 40],
	], m.PIT)


func _wings() -> void:
	_group([
		# west: the stagehands' card game, by the curtain's lever; swords waiting for the second act
		["restaurant/table_round_A_small", -16.5, -7.6, 0], ["dungeon/stool", -17.45, -7.5, 0], ["dungeon/stool", -15.55, -7.1, 0], ["dungeon/stool", -16.6, -8.5, 0], ["med_tankard", -16.45, -7.55, 100, TABLE],
		["weaponrack_armed", -16.6, -2.75, 180], ["dungeon/trunk_large_A", -18.35, -2.65, 178], ["choir_hat_box", -18.35, -2.65, 0, 0.752],
		["choir_case", -18.6, -10.3, 90], ["choir_case", -18.6, -9.75, 84],
		["med_sack", -14.8, -5.4, 0], ["med_rope", -14.7, -9.7, 0], ["med_candles", -18.3, -13.3, 0], ["crate", -17.3, -13.3, 5],
		# east: waiting for its entrance since the first act
		["med_banner", 18.35, -12.0, 270], ["med_dummy", 18.1, -10.6, 280], ["fire_extinguisher", 18.6, -5.9, 270], ["dungeon/barrel_large", 18.0, -4.6, 0],
		["med_rope", 14.9, -9.8, 90], ["med_sack", 14.75, -5.5, 0], ["med_sack", 15.6, -5.15, 40], ["choir_music_stand", 16.2, -2.7, 160], ["choir_chair", 17.0, -2.9, 200], ["tool_box", 14.7, -7.4, 85],
	])


func _lofts() -> void:
	# nobody can see up here: that is what it is for
	_group([
		["rocking_chair", -17.9, -3.0, 135], ["med_tankard", -17.3, -3.9, 0], ["med_sack", -18.2, -5.4, 30],
		["med_sack", 17.9, -5.2, 0], ["med_sack", 18.4, -4.5, 60], ["dungeon/barrel_small", 18.3, -2.7, 0], ["dungeon/stool", 14.4, -2.9, 0],
	], UP)


# --- the front of the house

func _foyer() -> void:
	for sg: float in [-1.0, 1.0]:
		m.B("fountain_small_holy", sg * 8.0, 21.2, 0)
		m.B("holy_candelabra", sg * 4.4, 24.2, 180)
		m.B("queue_rope", sg * 13.4, 19.0, 0)
		m.B("queue_rope", sg * 13.4, 22.0, 0)
	for e: Array in [[-14.4, 24.845, 180, 4, 13], [-8.0, 24.845, 180, 5, 14], [8.0, 24.845, 180, 5, 17], [14.4, 24.845, 180, 4, 15], [-15.845, 17.6, 90, 5, 16], [15.845, 17.6, 270, 5, 6]]:
		_pic(e[0], e[1], e[2], 2.0, e[3], 4 if e[3] == 5 else 0, e[4])
	_group([
		# seats along the front wall
		["choir_chair", -10.6, 24.3, 180], ["choir_chair", -9.8, 24.3, 180], ["choir_chair", -8.9, 24.2, 166], ["choir_chair", 8.8, 24.3, 180], ["choir_chair", 9.6, 24.3, 180], ["choir_chair", 10.55, 24.1, 200],
		["dungeon/table_small", -11.6, 24.2, 180], ["flower_vase_roses", -11.6, 24.2, 0, TABLE], ["flower_pot_geraniums", 14.9, 24.1, 0, 0.0, 1.6], ["flower_pot_geraniums", -14.9, 24.1, 40, 0.0, 1.6],
		["acre_urn", -2.75, 24.2, 0], ["acre_urn", 2.75, 24.2, 0],
		# under the stairs: programs, and a stand to read them at
		["bookshelf_low_holy", -5.0, 18.35, 0], ["med_lectern", 5.0, 18.6, 0],
		# at the doors to the cloakroom and the box office
		["restaurant/menu", 15.0, 18.7, 270], ["choir_hat_box", -15.2, 18.5, 0], ["choir_hat_box", -15.2, 18.5, 20, 0.384], ["med_candles", -15.3, 22.6, 90], ["med_candles", 15.3, 22.6, 270],
	])


func _cloakroom() -> void:
	# coats, coats, and a hatch behind the coats
	for e: Array in [[-24.8, 17.9, 90], [-21.2, 17.9, 90], [-24.8, 20.6, 90], [-21.2, 20.9, 90]]:
		m.B("clothes_rack", e[0], e[1], e[2], {"look": 2})
	_group([
		["furniture/cabinet_medium", -17.9, 18.2, 90], ["choir_hat_box", -17.9, 17.85, 0, TABLE], ["books", -17.95, 18.6, 92, TABLE], ["choir_chair", -18.9, 18.2, 90],
		["choir_hat_box", -27.4, 17.0, 0], ["choir_hat_box", -27.4, 17.0, 30, 0.384], ["choir_hat_box", -26.8, 17.2, 0],
		["dungeon/trunk_medium_A", -27.4, 19.5, 90], ["choir_case", -27.6, 20.7, 90], ["choir_case", -27.6, 21.3, 96], ["furniture/cabinet_small", -27.4, 23.4, 90],
		["dungeon/trunk_large_C", -24.2, 24.3, 180], ["halloween/bench", -20.6, 24.4, 180], ["yard_umbrella_yellow", -17.0, 24.3, 0],
	])


func _box_office() -> void:
	_group([
		# sold out since the beginning of time
		["furniture/table_medium_long", 20.0, 20.4, 90], ["printer_hp", 20.0, 19.8, 270, TABLE], ["books", 20.05, 21.0, 262, TABLE], ["med_tankard", 20.0, 20.4, 90, TABLE], ["furniture/chair_stool", 21.4, 20.4, 0],
		["dungeon/chest_gold", 26.9, 24.1, 200], ["dungeon/box_small", 27.3, 22.3, 0], ["dungeon/box_small", 27.3, 21.5, 7], ["furniture/cabinet_medium", 27.3, 18.4, 270], ["furniture/lamp_table", 27.3, 18.7, 0, TABLE],
		["choir_chair", 18.0, 24.2, 160], ["choir_chair", 17.0, 23.6, 90], ["bookcase_tall_holy", 24.6, 24.7, 180],
		# everybody who has a complaint, filed in the middle of the room
		["furniture/cabinet_medium", 23.7, 19.9, 90], ["furniture/cabinet_medium", 23.7, 21.45, 90], ["books", 23.7, 19.6, 80, TABLE], ["choir_hat_box", 23.7, 21.8, 0, TABLE], ["choir_chair", 22.7, 21.6, 80],
		["crate", 18.6, 17.2, 8], ["crate", 19.7, 17.15, 0], ["crate", 19.1, 17.2, 4, 0.904], ["choir_case", 21.7, 24.4, 180], ["rocking_chair", 21.0, 17.5, 20],
	])


# --- behind the stage

func _dock() -> void:
	# flats along the walls, none of them quite dry, and some in the middle that are
	for e: Array in [[14.4, -20.6, 20, 0], [15.8, -17.9, 200, 5], [24.3, -20.9, 340, 1], [24.0, -18.0, 165, 4]]:
		m.B("choir_scene", e[0], e[1], e[2], {"look": e[3]})
	for e: Array in [[11.9, -24.3, 0, 4], [15.6, -24.3, 0, 5], [25.6, -24.3, 0, 3], [27.3, -20.6, 270, 0], [27.3, -16.7, 270, 1]]:
		m.B("choir_scene", e[0], e[1], e[2], {"look": e[3]})
	_group([
		["tool_paint_white", 13.0, -22.9, 0], ["tool_brush", 12.2, -22.7, 80], ["tool_paint_white", 16.4, -22.8, 40], ["tool_paint_red", 26.3, -22.7, 0], ["tool_brush", 25.3, -22.6, 15], ["tool_paint_white", 26.3, -18.0, 0], ["tool_brush_medieval", 26.2, -19.1, 95],
		["med_workbench", 10.9, -16.4, 90], ["tool_plane", 10.9, -16.0, 80, 0.905], ["tool_box", 11.0, -17.75, 85], ["tool_sawhorse", 12.7, -16.2, 0], ["tool_sawhorse", 12.7, -17.5, 6], ["tool_saw", 13.9, -18.3, 60], ["tool_nails", 13.4, -15.6, 0],
		["crate", 19.0, -24.2, 3], ["crate", 20.1, -24.25, 0], ["crate", 19.5, -24.2, 8, 0.904], ["dungeon/box_large", 22.4, -24.0, 0], ["dungeon/box_small", 22.45, -24.0, 12, 1.125], ["med_handcart", 17.6, -15.2, 100],
		["med_rope", 20.4, -14.9, 0], ["dungeon/barrel_large", 25.9, -14.9, 0], ["barrel", 21.6, -14.7, 0], ["bench", 19.4, -15.0, 90],
	])


func _props_room() -> void:
	# the only room in the game where everything really is a prop
	_rack(-9.2, -24.45, 0, [["med_cauldron*0.65", "halloween/pumpkin_orange*0.85+pumpkin*0.8"], ["halloween/skull*0.9+halloween/skull*0.9", "med_tankard+med_tankard"], ["cake_layer*0.8+bread_basket*0.7", "plush_raccoon"], ["halloween/lantern_standing+halloween/lantern_standing_gothic", "sarge_penguin"]])
	_rack(-5.6, -24.45, 0, [["dungeon/chest*0.7", "crate*0.7+crate*0.7"], ["potion_jar_tall*0.8+honey_pot*0.6", "pie_cherry"], ["party_disco_ball", "books+furniture/book_set"], ["", "choir_hat_box+choir_hat_box"]])
	_rack(3.6, -24.45, 0, [["evil_pot_gnasher*0.8+furniture/cactus_medium_A*0.9", "med_jar*0.65+acre_urn*0.5"], ["halloween/skull*0.9", "dungeon/plate_stack"], ["cupcake_giant*0.7+donut_tower*0.7", "weapon_shield_round*0.8"], ["dungeon/box_small", "sport_beachball*0.7"]])
	_rack(-7.4, -21.6, 0, [["jack_o_lantern_grin", "winter_present_box+sandbox_sandcastle"], ["weapon_angel_sword", "halloween/skull*0.8"], ["", "dungeon/plate_food_A"], ["weapon_shield_heater", ""]])
	_rack(-7.4, -17.2, 180, [["tool_anvil*0.8", "dungeon/trunk_medium_A"], ["halloween/bone_C", "med_tankard+med_tankard"], ["snowball_small+snowball_small", ""], ["", "acre_basket"]])
	_rack(6.2, -17.2, 180, [["dungeon/chest_gold*0.7", "honey_pot*0.65"], ["", "band_lute"], ["fruit_banana_giant", "halloween/skull*0.8"], ["plush_raccoon", "choir_hat_box"]])
	m.B("choir_scene", 7.8, -24.2, 0, {"look": 2})   # (a cardboard moon)
	_group([
		# in the middle, under its own lamp: the throne, and what was on it
		["med_throne", -1.0, -23.6, 0], ["med_candles", -2.2, -23.9, 0], ["med_candles", 0.2, -23.9, 0], ["halloween/skull", -1.0, -22.3, 15],
		# the table for tonight, everything in its place
		["dungeon/table_medium_tablecloth", -3.4, -19.6, 0], ["med_tankard", -3.75, -19.3, 30, TABLE], ["halloween/skull", -3.0, -19.9, 340, TABLE, 0.8], ["weapon_dagger", -3.05, -19.15, 8, TABLE],
		["dungeon/table_medium_tablecloth", 1.6, -19.6, 0], ["flower_vase_roses", 1.2, -19.9, 0, TABLE], ["pie_cherry", 1.85, -19.4, 0, TABLE],
		# too large for a shelf
		["halloween/coffin", -10.6, -16.1, 95], ["halloween/gravestone", -8.4, -14.7, 180], ["snowman_angel", -11.2, -22.2, 90], ["beach_surfboard", 9.4, -22.3, 270], ["pteranodon_jessique", 1.6, -16.4, 200], ["evil_pot_watchers", 5.6, -21.4, 40],
		["weaponrack_armed", 0.0, -14.7, 180], ["med_scarecrow", 9.1, -15.0, 235], ["med_wheel", -2.0, -14.75, 180],
		["tnt_crate", 2.4, -14.8, 176], ["rocket_big", 3.4, -14.8, 0], ["town_bin", -11.4, -17.9, 0],
	])


func _costumes() -> void:
	for e: Array in [[-25.6, -23.4, 0], [-22.6, -23.4, 0], [-19.6, -23.4, 0], [-24.2, -20.9, 0], [-21.2, -20.9, 0], [-22.7, -18.4, 0], [-15.8, -22.0, 90], [-25.6, -16.3, 90]]:
		m.B("clothes_rack", e[0], e[1], e[2], {"look": 1 if e[0] in [-22.6, -24.2, -15.8] else 2})
	_group([
		# at the mirrors
		["furniture/cabinet_medium", -27.35, -16.4, 90], ["furniture/lamp_table", -27.4, -16.75, 0, TABLE], ["choir_chair", -26.3, -16.4, 262], ["furniture/cabinet_medium", -27.35, -18.4, 90], ["choir_hat_box", -27.35, -18.6, 0, TABLE], ["choir_chair", -26.2, -18.5, 300],
		# hats
		["choir_hat_box", -13.0, -24.3, 0], ["choir_hat_box", -13.0, -24.3, 15, 0.384], ["choir_hat_box", -13.0, -24.3, 40, 0.768], ["choir_hat_box", -13.8, -24.4, 0], ["choir_hat_box", -13.75, -24.4, 20, 0.384], ["choir_hat_box", -14.6, -24.3, 0],
		# the dressmaker's
		["med_dummy", -17.3, -18.9, 200], ["med_dummy", -18.9, -18.1, 160], ["med_wheel", -20.2, -15.0, 180], ["rocking_chair", -18.8, -15.4, 200],
		["dungeon/trunk_large_A", -27.2, -24.1, 90], ["dungeon/trunk_medium_B", -12.9, -16.6, 270], ["dungeon/trunk_medium_C", -12.95, -15.6, 262], ["acre_basket", -17.1, -15.0, 10],
		# unpacked as far as the hats
		["dungeon/trunk_large_B", -25.1, -18.7, 20], ["choir_hat_box", -25.1, -18.7, 0, 0.754], ["choir_hat_box", -20.7, -17.3, 0], ["choir_hat_box", -20.65, -17.3, 25, 0.384], ["med_dummy", -16.2, -16.9, 220], ["dungeon/trunk_large_C", -18.0, -21.6, 80], ["choir_chair", -14.4, -17.6, 250],
	])


func _practice_rooms() -> void:
	# A: the harp, and everybody who was to accompany it
	_group([["choir_harp", -26.8, -12.9, 60], ["dungeon/stool", -27.5, -12.05, 0], ["choir_music_stand", -25.7, -12.4, 250], ["choir_case", -21.0, -13.6, 0], ["med_candles", -20.0, -10.5, 180], ["band_lute", -25.0, -10.7, 172]])
	_place(-22.3, -11.3, -26.4, -12.6, 0.0)
	# B: the soprano and her harpsichord
	_group([["band_harpsichord", -25.6, -7.9, 40], ["dungeon/stool", -24.7, -7.0, 0], ["flower_bucket_tulips", -27.5, -6.7, 0], ["choir_hat_box", -22.2, -9.5, 0], ["choir_music_stand", -23.9, -8.6, 90], ["med_tankard", -21.6, -9.5, 0], ["choir_chair", -20.2, -9.2, 290]])
	# C: whoever this is, the other rooms asked for the thick door
	_group([["band_bassdrum", -26.9, -4.4, 70], ["band_snare", -26.0, -3.3, 100], ["band_xylophone", -26.2, -5.3, 60], ["dungeon/stool", -27.5, -3.2, 0], ["band_tambourine", -25.1, -4.3, 0], ["band_bagpipes", -20.4, -2.6, 180], ["choir_music_stand", -24.9, -3.0, 280], ["choir_case", -19.7, -5.5, 270]])


# --- the library, the instruments, the tea

func _library() -> void:
	# one song, in every edition
	for e: Array in [[-27.35, 1.95, 180], [-26.2, 1.95, 180], [-27.35, 2.37, 0], [-26.2, 2.37, 0], [-27.35, 10.8, 180], [-26.2, 10.8, 180], [-27.35, 11.22, 0], [-26.2, 11.22, 0], [-26.6, 15.65, 180], [-19.2, -1.6, 0]]:
		_group([["bookcase_tall_holy", e[0], e[1], e[2]]])
	_group([
		["bookshelf_low_holy", -18.35, 6.9, 270], ["bookshelf_low_holy", -18.35, 8.05, 270],
		# the reader's corner, and the editions nobody has put back
		["dungeon/table_medium", -23.4, 13.3, 0], ["dungeon/table_medium", -21.85, 13.3, 0], ["books", -23.7, 13.1, 20, TABLE], ["books", -21.7, 13.6, 340, TABLE], ["med_tankard", -22.9, 13.0, 0, TABLE], ["choir_chair", -23.4, 12.1, 8], ["choir_chair", -21.8, 14.55, 184],
		["rocking_chair", -19.3, 14.7, 225], ["furniture/lamp_standing", -18.75, 13.6, 0], ["books", -20.1, 14.0, 60],
		["med_lectern", -26.7, 7.0, 90], ["med_candles", -27.4, 6.0, 90], ["books", -25.2, 3.3, 25], ["choir_music_stand", -19.3, 1.2, 300], ["med_candles", -18.7, 0.2, 0],
	])
	_pic(-27.845, 6.9, 90, 2.3, 6, 0, 14)
	_pic(-18.155, 9.9, 270, 2.3, 4, 0, 16)


func _instruments() -> void:
	_rack(27.45, -11.6, 270, [["choir_case*0.55+choir_case*0.55", "band_accordion+band_accordion"], ["band_trumpet", "band_lute"], ["band_violin", "band_tambourine+band_tambourine"], ["choir_hat_box", "band_trumpet"]])
	_rack(27.45, -5.0, 270, [["band_accordion", "choir_case*0.55"], ["band_violin", "band_violin"], ["band_trumpet", "band_tambourine"], ["", "band_lute"]])
	_group([
		["band_bass", 27.3, -9.2, 268], ["band_bass", 27.35, -8.35, 274], ["band_tuba", 27.2, -7.3, 262], ["choir_harp", 20.1, -12.9, 45], ["choir_harp", 21.3, -13.3, 20],
		["choir_case", 19.6, -5.9, 90], ["choir_case", 19.6, -5.3, 86], ["choir_case", 19.6, -4.7, 95], ["band_snare", 20.0, -3.4, 60], ["band_bagpipes", 21.0, -2.7, 180], ["band_harpsichord", 23.4, -8.2, 200], ["dungeon/stool", 23.0, -7.0, 0],
	])


func _tea_room() -> void:
	# the counter: eleven kinds of cake, and one urn
	_group([
		["dungeon/table_medium_tablecloth", 27.05, 4.4, 0], ["dungeon/table_medium_tablecloth", 27.05, 5.95, 0], ["dungeon/table_medium_tablecloth", 27.05, 7.5, 0],
		["cake_tiered", 27.2, 4.2, 0, TABLE], ["bakery_macarons", 27.3, 5.0, 0, TABLE], ["cake_layer", 27.0, 5.8, 0, TABLE], ["donut_tower", 27.4, 6.45, 0, TABLE], ["pie_cherry", 26.7, 7.1, 0, TABLE], ["dungeon/plate_stack", 27.3, 7.8, 0, TABLE],
		["med_casks", 27.4, 9.3, 270], ["med_churn", 27.4, 3.2, 0],
		["flower_pot_geraniums", 27.4, 15.4, 0, 0.0, 1.6], ["flower_pot_geraniums", 18.6, 15.4, 0, 0.0, 1.6], ["fire_extinguisher", 18.4, 7.5, 90],
	])
	for e: Array in [[27.845, 0.6, 270, 5, 5], [27.845, 11.2, 270, 6, 0], [18.155, 7.5, 90, 4, 9], [25.6, 15.845, 180, 4, 4]]:
		_pic(e[0], e[1], e[2], 2.35, e[3], 0, e[4])
	# five tables: this is where the choir is, or was
	for e: Array in [[21.2, 1.4, [95.0, 215.0, 330.0], "med_tankard"], [21.6, 6.0, [80.0, 190.0, 300.0], "flower_vase_roses"], [24.6, 8.6, [20.0, 140.0, 262.0], "pie_cherry"], [21.4, 10.6, [60.0, 180.0], "med_tankard"], [25.6, 12.9, [0.0, 125.0, 240.0], "flower_vase_roses"], [24.7, 2.3, [35.0, 160.0, 275.0], "cake_layer"]]:
		_group([["restaurant/table_round_A_small", e[0], e[1], 0], [e[3], float(e[0]) + 0.05, float(e[1]) - 0.06, 40, TABLE]])
		for i in (e[2] as Array).size():
			var out: Vector2 = Vector2(sin(deg_to_rad(e[2][i])), cos(deg_to_rad(e[2][i]))) * float([1.12, 1.2, 1.14][i])
			_group([["choir_chair", e[0] + out.x, e[1] + out.y, float(e[2][i]) + 180.0 + [0.0, 22.0, -9.0][i]]])


# --- signs: the rooms' own hang over their doors already (choir_practice.gd); here the rest, the bills, and a word to the choir

func _signs() -> void:
	const OUT := 0.18   # from the line between two rooms to the wall's face
	for e: Array in [[5, -12.0, -19.5, 90], [6, 10.0, -19.5, 270], [18, -19.0, -8.0, 270], [7, 23.5, -2.0, 0]]:
		_sign(e[0], e[1], e[2], e[3], m.STAGE + 2.72, OUT)
	_sign(3, -2.35, 16.0, 0, m.HOUSE + 1.45, OUT)
	for e: Array in [[1, -5.4, 180], [2, 5.4, 180]]:
		_sign(e[0], e[1], 25.0, e[2], m.HOUSE + 1.1, OUT)


func _sign(look: int, x: float, z: float, yaw: float, y: float, out: float) -> void:
	var at := Vector2(x, z) + Vector2(0, out).rotated(-deg_to_rad(yaw))
	m.A("choir_sign", at.x, y, at.y, yaw, {"look": look})
