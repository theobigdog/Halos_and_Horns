# Last Call (Dec 23 2026, a rough layout for Ted to choose from): one neon shopping street at night in the rain, 72 m across.
#   godot --headless --path . -s res://tools/new_maps/last_call.gd
# The street runs west to east and a second leg goes north from it, so nobody sees all of it at once. Eight walk-in shops face it; most have a
# back door on the alley behind (north) or the service lane (south), and there is a gap between any two shops, so every way leads round again.
# Solid city buildings close the edges and the street's three ends. Heights: road 0.02, curb 0.16, sidewalk 0.13, shop floors 0.15.
# North is -z. Every place and number is a first guess. Not used by the game.
extends SceneTree

const ROAD := 0.02
const WALK := 0.13
const LEG := 4.5                 # the middle of the leg that goes north
const PINK := "#ff3fa0"
const GREEN := "#4dff8a"
const ORANGE := "#ff8a2a"
const CYAN := "#38dcff"
const VIOLET := "#9a5cff"
const RED := "#ff3b30"
const WARM := "#ffd9a0"
# name: [kind, look, x, z, yaw, more]
const SHOPS := {
	"laundry": ["laundromat", 2, -22.4, -6.2, 0, {}],
	"music": ["music", 1, -9.9, -5.2, 0, {}],
	"demon": ["demon_store", 3, 18.4, -5.3, 0, {}],
	"computer": ["computer_shop", 2, 16.9, -23.8, 270, {}],
	"butcher": ["butcher_shop", 2, -21.5, 21.2, 180, {}],
	"cafe": ["halo_cafe", 0, -8.4, 20.2, 180, {}],
	"corner": ["shop", 3, 3.1, 19.8, 180, {"sign": "Last Call"}],
	"pawn": ["pawn_shop", 0, 16.3, 19.7, 180, {}],
}

var k: RefCounted
var space: PhysicsDirectSpaceState3D
var stocked := []                # [shop, x, z] of what stands in one already
var tops := {}                   # shop -> a copy standing off to the side, to feel its shelves with


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Last Call", 36.0, 11, {"time": "night", "weather": "rain", "backdrop": "city",
			"ceiling": 26, "ground_color": "#4a4b55", "wall_color": "#3a3a44"})
	var n := 0
	for s: String in SHOPS:
		var q: Array = SHOPS[s]
		var node: Node3D = k.HB.make(q[0], q[1])
		node.position = Vector3(60.0 * n, 0, 500)
		root.add_child(node)
		tops[s] = node.position
		n += 1
	for i in 4:
		await physics_frame
	space = root.get_world_3d().direct_space_state
	_street()
	_buildings()
	_shops()
	_fill("laundry", 5, ["tool_paint_white", "furniture/cactus_small_B", "furniture/book_set", "plush_raccoon", "restaurant/papertowel"])
	_fill("music", 7, ["band_accordion", "party_disco_ball", "band_violin", "furniture/book_set", "furniture/pictureframe_standing_A", "band_accordion", "plush_raccoon"])
	_fill("demon", 11, ["evil_pot_watchers", "potion_jar_tall", "halloween/pumpkin_orange_small", "dungeon/candle_triple", "dungeon/trunk_small_A", "dynamite_bundle", "halloween/lantern_standing_gothic", "halloween/skull"])
	_fill("computer", 6, ["printer_hp", "furniture/book_set", "sarge_penguin", "furniture/cactus_small_B", "fire_extinguisher", "furniture/pictureframe_standing_B"])
	_fill("butcher", 5, ["restaurant/jar_B_large", "restaurant/jar_C_medium", "restaurant/papertowel", "restaurant/menu", "cheese_grater"])
	_fill("cafe", 5, ["restaurant/jar_A_large", "restaurant/jar_D_medium", "restaurant/menu", "flower_vase_roses", "furniture/cactus_small_B"])
	_fill("corner", 8, ["dungeon/bottle_A_brown", "dungeon/bottle_B_green", "med_tankard", "dungeon/bottle_A_labeled_green", "restaurant/menu", "dungeon/bottle_B_brown", "dungeon/candle_melted"])
	_fill("pawn", 8, ["furniture/pictureframe_standing_A", "sarge_penguin", "dungeon/trunk_small_B", "band_violin", "rocket_heart", "halloween/lantern_standing_victorian", "plush_raccoon"])
	for s: Array in [["demon", ORANGE, 5.0], ["butcher", WARM, 2.2], ["pawn", WARM, 2.6], ["laundry", CYAN, 1.2]]:   # (these four were too dark to look for anything)
		k.light(SHOPS[s[0]][2], 2.9, SHOPS[s[0]][3], s[1], 9.0, s[2])
	_neon()
	_cars()
	_walks()
	_alley()
	_lot()
	_south()
	k.shrine(4.5, 5.0, ROAD)   # (in the middle of the crossing: seen from all three streets)
	k.finished = true
	k.save("last_call")
	for x in [-24.0, 0.0, 24.0]:   # (for the picture from above only: a little light on the roofs)
		for z in [-24.0, 0.0, 24.0]:
			k.light(x, 20.0, z, "#a9a6d6", 34.0, 1.9)
	k.said = []
	k.save("last_call_lit")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


func P(id: String, x: float, z: float, yaw := -1.0, y := 0.0, more := {}) -> void:
	k.prop(id, x, z, yaw, y, more)


func M(id: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	var q := {"loose": true}
	q.merge(more, true)
	k.m("city/" + id, x, z, yaw, q)
	var s: Array = k.Models.entry("city/" + id).get("size", [1, 1, 1])
	if not id.begins_with("road"):
		k.take(x, z, s[0], s[2], yaw, id)


# --- the street

func _street() -> void:
	var low := {"y": -0.29}
	k.m("city/road_tsplit", LEG, 7.5, 90, {"loose": true, "y": -0.29})
	for x in [-31.5, -22.5, -13.5, -4.5, 13.5, 22.5, 31.5]:
		k.m("city/road_straight_crossing" if x in [-4.5, 13.5] else "city/road_straight", x, 7.5, 90, {"loose": true, "y": -0.29})
	for z in [-1.5, -10.5, -19.5, -28.5]:
		k.m("city/road_straight_crossing" if z == -1.5 else "city/road_straight", LEG, z, 0, {"loose": true, "y": -0.29})
	# the wet shine over it all, in lengths (each mirrors the lights nearest to it), its x along the street
	for i in 8:
		var x := -31.5 + 9.0 * i
		_wet(x, 7.5, 9.0, 8.1, 0, ROAD + 0.009, 2 if i == 4 else 0)
	for i in 4:
		_wet(LEG, 3.45 - 9.36 * (i + 0.5), 9.36, 8.1, 90, ROAD + 0.009, 0)
	for q: Array in [[-30, 0, 0, 3], [9, 0, 30, 3], [-30, 12, 30, 15.4], [-3, -30, 0, 0], [9, -30, 12, 0]]:
		var w: float = q[2] - q[0]
		var d: float = q[3] - q[1]
		var n := roundi(maxf(w, d) / 10.0)
		for i in n:
			if w > d:
				_wet(q[0] + w * (i + 0.5) / n, q[1] + d * 0.5, w / n, d, 0, WALK + 0.005, 1)
			else:
				_wet(q[0] + w * 0.5, q[1] + d * (i + 0.5) / n, d / n, w, 90, WALK + 0.005, 1)
	# sidewalks, in short lengths (the rain's puddles keep their distance from a piece by its length)
	_walk(-30, 0, 0, 3)
	_walk(9, 0, 30, 3)
	_walk(-30, 12, 30, 15.4)
	_walk(-3, -30, 0, 0)
	_walk(9, -30, 12, 0)


func _wet(x: float, z: float, long: float, wide: float, yaw: float, y: float, look: int) -> void:
	k.pieces.append({"type": "building", "kind": "wet_street", "look": look, "pos": [x, y, z], "rot": [0, yaw, 0], "size": [snappedf(long, 0.001), 1, snappedf(wide, 0.001)]})


func _walk(x0: float, z0: float, x1: float, z1: float) -> void:
	var w := x1 - x0
	var d := z1 - z0
	var n := roundi(maxf(w, d) / 5.0)
	for i in n:
		var c := Vector2(x0 + w * (i + 0.5) / n, z0 + d * 0.5) if w > d else Vector2(x0 + w * 0.5, z0 + d * (i + 0.5) / n)
		var s := Vector2(w / n, d) if w > d else Vector2(w, d / n)
		k.pieces.append({"type": "sidewalk", "pos": [c.x, WALK - 0.3, c.y], "size": [s.x, 0.3, s.y]})   # (a slab is at least 0.3 m thick: map_data.gd)


# Solid buildings all round, their fronts to the middle, wall to wall, each row's ends let into the houses of the next: [letter, x, z, yaw, what is
# behind the windows]
const ROUND := [
	# (the first one stands 1 cm back: its front was in one plane with the trim of the next row's end. Dec 26)
	# west end, then north (behind the lot, across the leg's end, behind the computer shop), east end, south
	["F", -33.01, -30.6, 90, 8], ["C", -33, -23.4, 90, 0], ["E", -32.8, -16.2, 90, 11], ["D", -33, -8.1, 90, 1], ["F", -33, 0.0, 90, 0], ["H", -33, 9.0, 90, 10],
	["B", -33, 17.1, 90, 0], ["G", -32.8, 25.2, 90, 4], ["A", -32.8, 32.4, 90, 0],
	["F", -25.85, -33, 0, 0], ["D", -17.75, -33, 0, 1], ["G", -9.65, -32.8, 0, 9], ["H", -0.65, -33, 0, 10], ["F", 8.35, -33, 0, 0], ["A", 15.55, -32.8, 0, 6], ["C", 20.95, -33, 0, 1], ["B", 27.25, -33, 0, 0],
	["E", 32.8, -31.3, 270, 2], ["D", 33, -23.2, 270, 0], ["G", 32.8, -15.1, 270, 11], ["F", 33, -6.1, 270, 1], ["H", 33, 2.9, 270, 10], ["E", 32.8, 11.9, 270, 7],
	["C", 33, 19.1, 270, 0], ["H", 33, 26.3, 270, 0], ["C", 33, 33.5, 270, 0],
	["B", -26.75, 33, 180, 1], ["A", -20.45, 32.8, 180, 7], ["B", -14.15, 33, 180, 0], ["A", -7.85, 32.8, 180, 5], ["A", -2.45, 32.8, 180, 11], ["B", 3.85, 33, 180, 1], ["A", 10.15, 32.8, 180, 3],
	["B", 16.45, 33, 180, 0], ["A", 22.75, 32.8, 180, 8], ["C", 28.15, 33, 180, 0]]
const WIDE := {"A": 5.4, "B": 7.2, "C": 5.4, "D": 7.2, "E": 9.0, "F": 9.0, "G": 9.0, "H": 9.0}


# Two houses that touch have their rims, bands and roofs at one height, and where those meet they flickered (Dec 26). So each stands a few
# millimeters deeper in the ground than the one beside it, and the two rows whose ends run into the others deeper than those.
const DEEPER := 0.004


func _buildings() -> void:
	for yaw: int in [90, 0, 270, 180]:
		var row := _row(yaw)
		for q: Array in ROUND.filter(func(h: Array) -> bool: return h[3] == yaw):
			M("building_%s_withoutBase" % q[0], q[1], q[2], q[3], {"lit": true, "inside": q[4], "y": -DEEPER * ((row.find(q) % 2) + (2 if yaw in [0, 180] else 0))})
	_backs()
	M("building_A_withoutBase", 28.4, -3.3, 0, {"lit": true, "inside": 3, "y": -DEEPER * 2.0})      # beside the demon store
	M("building_D_withoutBase", 26.5, 18.6, 180, {"lit": true, "inside": 1, "y": -DEEPER * 2.0})    # beside the pawn shop


# Half a meter was left between the backs of those houses and the map's edge: a demon got in there and was stuck (Dec 24). Solid now, from inside
# their back walls to past the edge, as high as the rim of the roof in front of it: nothing to fall into from up there either.
const BACK := 35.7     # (under the rim of every kind of house)
const PAST := 36.7


func _backs() -> void:
	for yaw: int in [90, 0, 270, 180]:
		var out: float = -1.0 if yaw in [90, 0] else 1.0
		var ns: bool = yaw in [0, 180]
		var runs := []   # [from, to, how high, where it starts]
		for q: Array in _row(yaw):
			var c: float = q[1] if ns else q[2]
			var w: float = WIDE[q[0]] * 0.5
			if q[0] == "H":   # (its tower, on the left as you face the street, and the lower wing)
				var turn: float = 1.0 if yaw in [0, 270] else -1.0
				var cut: float = c + 0.9 * turn
				runs.append([c - w, cut, 13.2 if turn > 0.0 else 10.05, BACK])
				runs.append([cut, c + w, 10.05 if turn > 0.0 else 13.2, BACK])
			else:
				runs.append([c - w, c + w, _rim(q), BACK])
		# the corners go with the north and south rows: from the end of the last house of the row beside, as high as the taller of the two
		var ends := [_corner(90, out), _corner(270, out)] if ns else [_corner(yaw, -1.0), _corner(yaw, 1.0)]
		if ns:
			runs.push_front([-PAST, runs[0][0], maxf(runs[0][2], ends[0][1]), ends[0][0]])
			runs.append([runs[-1][1], PAST, maxf(runs[-1][2], ends[1][1]), ends[1][0]])
		else:
			runs[0][0] = -ends[0][0]
			runs[-1][1] = ends[1][0]
		var one := []
		for r: Array in runs:
			if not one.is_empty() and one[-1][2] == r[2] and one[-1][3] == r[3]:
				one[-1][1] = r[1]
			else:
				one.append(r)
		for i in one.size() - 1:   # (where the height changes: the end of the high one 2 cm inside its house's side wall, not in one plane with it. Dec 26)
			if one[i][2] != one[i + 1][2] or one[i][3] != one[i + 1][3]:   # (or how deep it starts, at the two corners)
				var in_by := 0.02 if one[i + 1][2] > one[i][2] or (one[i + 1][2] == one[i][2] and i == 0) else -0.02
				one[i][1] += in_by
				one[i + 1][0] += in_by
		for r: Array in one:
			var mid := (float(r[0]) + float(r[1])) * 0.5
			var long := float(r[1]) - float(r[0])
			var deep: float = PAST - r[3]
			var off: float = out * (PAST + r[3]) * 0.5
			k.pieces.append({"type": "block", "pos": [mid if ns else off, r[2] * 0.5, off if ns else mid], "size": [long if ns else deep, r[2], deep if ns else long], "color": "#2a2a33"})


# The houses that face `yaw`, west to east or north to south.
func _row(yaw: int) -> Array:
	var row := ROUND.filter(func(h: Array) -> bool: return h[3] == yaw)
	var by := 1 if yaw in [0, 180] else 2
	row.sort_custom(func(a: Array, b: Array) -> bool: return a[by] < b[by])
	return row


func _rim(q: Array) -> float:
	return 6.9 if q[0] in ["A", "B"] else 10.05


# The end of the west (90) or east (270) row, north (-1) or south (1): [how far out its last house's side wall is, how high its roof]
func _corner(yaw: int, side: float) -> Array:
	var q: Array = _row(yaw)[0 if side < 0.0 else -1]
	return [absf(q[2]) + WIDE[q[0]] * 0.5 - 0.2, _rim(q)]


func _shops() -> void:
	for s: String in SHOPS:
		var q: Array = SHOPS[s]
		var more := {"look": q[1], "pad": 0.1}
		more.merge(q[5])
		k.b(q[0], q[2], q[3], q[4], more)
	# goods on the shelves, counters, stages and floors, in each shop's own metres (its front is +z)
	for g: Array in [
			["music", "band_bassdrum", -3.52, -1.8, 0], ["music", "band_snare", -2.9, -1.9, 0], ["music", "band_bass", -1.3, -2.9, 330], ["music", "band_violin", 1.7, 0.72, 0],
			["music", "band_trumpet", -1.75, 0.72, 0], ["music", "band_harpsichord", 2.6, -2.6, 0], ["music", "band_guitar", 4.3, 3.7, 0], ["music", "band_accordion", -3.9, 3.7, 0],
			["music", "band_xylophone", -3.6, 1.9, 20],
			["laundry", "furniture/pillow_A", 3.8, 2.0, 15], ["laundry", "plush_raccoon", -0.6, -0.5, 30], ["laundry", "restaurant/papertowel", -0.6, -2.0, 0], ["laundry", "city/box_B", 1.6, -3.9, 20],
			["laundry", "furniture/chair_stool", 1.5, 1.4, 0], ["laundry", "med_bucket", -2.2, 2.6, 40],
			["demon", "halloween/skull_candle", -2.6, -0.3, 0], ["demon", "powder_keg", -3.6, 2.4, 0], ["demon", "evil_pot_gnasher", 3.9, 2.6, 0], ["demon", "weapon_demon_blade", -4.0, 3.7, 10],
			["demon", "halloween/skull", 2.2, 3.52, 340], ["demon", "bookshelf_low_hell", -2.4, -3.6, 0], ["demon", "dynamite_bundle", 2.3, 0.6, 0], ["demon", "rocket_horns", 1.6, 0.6, 0],
			["computer", "printer_hp", -4.3, 0.7, 90], ["computer", "server_rack", 2.0, -3.3, 0], ["computer", "city/box_A", -0.8, 0.9, 25], ["computer", "city/box_B", 0.2, 1.4, 60],
			["computer", "furniture/chair_C", -3.0, -0.2, 270], ["computer", "furniture/lamp_table", -4.3, -0.8, 0],
			["butcher", "restaurant/food_ingredient_ham", -2.6, -2.8, 20], ["butcher", "restaurant/food_ingredient_steak", 0.7, -3.0, 0], ["butcher", "restaurant/crate_ham", 3.9, 3.0, 0],
			["butcher", "restaurant/crate_steak", 4.4, -0.2, 90], ["butcher", "restaurant/food_ingredient_ham_cooked", -3.6, 4.8, 90], ["butcher", "med_bucket", -4.9, 2.9, 0],
			["cafe", "cake_tiered", -0.95, -1.5, 0], ["cafe", "donut_tower", -2.9, -1.5, 0], ["cafe", "flower_vase_roses", -0.47, 2.42, 0], ["cafe", "restaurant/chair_B", 1.6, 2.6, 250],
			["cafe", "cupcake_giant", 0.6, -3.0, 0], ["cafe", "honey_pot", -0.9, 0.5, 30],
			["corner", "bread_basket", -0.8, -2.45, 0], ["corner", "restaurant/jar_B_large", -1.6, -0.9, 0], ["corner", "restaurant/ketchup", 0.6, -0.9, 0], ["corner", "med_apples", 3.0, 1.6, 0],
			["corner", "restaurant/crate_tomatoes", -3.1, 2.6, 0], ["corner", "flower_bucket_tulips", 3.4, 3.2, 0],
			["pawn", "band_tuba", -4.2, 2.9, 90], ["pawn", "furniture/lamp_table", -1.6, 0.0, 0], ["pawn", "weapon_shield_round", 1.8, 0.0, 0], ["pawn", "sport_bicycle", 2.9, 2.9, 10],
			["pawn", "dungeon/chest_gold", -4.0, 0.9, 90], ["pawn", "tool_drill", -3.2, -2.17, 0], ["pawn", "furniture/armchair", 0.2, -2.6, 0]]:
		_stock(g[0], g[1], g[2], g[3], g[4])


# Puts a thing on whatever is under this spot of a shop (floor, shelf, counter): felt for on the copy standing off to the side.
func _stock(shop: String, id: String, lx: float, lz: float, turn: float) -> void:
	stocked.append([shop, lx, lz])
	var q: Array = SHOPS[shop]
	var o: Vector3 = tops[shop]
	var hs := []
	for d: Vector2 in [Vector2.ZERO, Vector2(0.15, 0), Vector2(-0.15, 0), Vector2(0, 0.15), Vector2(0, -0.15)]:
		var a := o + Vector3(lx + d.x, 2.1, lz + d.y)
		var ray := PhysicsRayQueryParameters3D.create(a, a - Vector3(0, 2.6, 0))
		var hit := space.intersect_ray(ray)
		hs.append(snappedf(hit["position"].y - o.y, 0.01) if not hit.is_empty() else -9.0)
	if hs.max() - hs.min() > 0.03 or hs[0] < 0.0:
		k.said.append("%s in %s does not lie flat: %s" % [id, shop, str(hs)])
	var at := Vector2(q[2], q[3]) + Vector2(lx, lz).rotated(-deg_to_rad(q[4]))
	k.prop(id, at.x, at.y, fposmod(turn + q[4], 360.0), hs[0])


func _fill(shop: String, many: int, ids: Array) -> void:
	var q: Array = SHOPS[shop]
	k.copies[shop] = [q[0], tops[shop], q[2], q[3], q[4], stocked.filter(func(v): return v[0] == shop).map(func(v): return Vector2(v[1], v[2]))]
	k.fill(shop, many, ids, self)


# --- the light: the shops' neon spills out on the wet road

func _neon() -> void:
	for l: Array in [
			[-22.4, 2.4, PINK], [-9.9, 2.4, ORANGE], [18.4, 2.4, RED], [-21.5, 12.8, RED], [-8.4, 12.8, CYAN], [3.1, 12.8, VIOLET], [16.3, 12.8, GREEN], [28.4, 1.8, VIOLET]]:
		var hot: bool = l[2] in [PINK, RED]   # these two drown the road at the strength the others need
		k.light(l[0], 3.2, l[1], l[2], 11.0, 1.7 if hot else 3.6)
	k.light(10.6, 2.9, -23.8, CYAN, 12.0, 5.0)
	k.light(6.0, 1.5, -23.8, CYAN, 9.0, 3.0)
	k.light(-1.4, 2.6, -14.8, PINK, 9.0, 3.0)
	k.light(4.5, 2.8, -6.0, VIOLET, 9.0, 2.6)
	k.light(26.0, 2.6, 13.0, ORANGE, 8.0, 2.5)
	# street lights: north walk, south walk, the leg
	for x in [-28.4, -16.8, -4.6, 11.0, 25.0]:
		M("streetlight", x, 2.5, 90, {"y": WALK})
	for x in [-28.8, -14.2, -2.6, 9.7, 22.6]:
		M("streetlight", x, 12.5, 270, {"y": WALK})
	for z in [-9.0, -28.0]:
		M("streetlight", -0.6, z, 180, {"y": WALK})
	M("streetlight", 9.6, -17.0, 0, {"y": WALK})
	M("trafficlight_A", -0.8, 2.3, 0, {"y": WALK})
	M("trafficlight_A", 9.8, 2.3, 0, {"y": WALK})
	M("trafficlight_B", 5.9, 12.7, 180, {"y": WALK})
	# the arch over the street, and the wall of lights that closes its east end
	k.pieces.append({"type": "building", "kind": "neon_arch", "look": 0, "pos": [-5.2, WALK, 7.5], "rot": [0, 90, 0]})
	k.pieces.append({"type": "building", "kind": "neon_wall", "look": 0, "pos": [30.0, 2.2, 7.5], "rot": [0, 270, 0]})
	k.light(27.0, 5.0, 7.5, PINK, 12.0, 2.2)
	# the street going north: signs on the two shops' side walls, a second arch by the alley
	k.pieces.append({"type": "building", "kind": "neon_sign", "look": 3, "pos": [-4.38, 2.9, -4.4], "rot": [0, 90, 0], "size": [1.25, 1.25, 1.25]})
	k.pieces.append({"type": "building", "kind": "neon_sign", "look": 4, "pos": [12.88, 2.9, -5.6], "rot": [0, 270, 0], "size": [1.25, 1.25, 1.25]})
	k.pieces.append({"type": "building", "kind": "neon_arch", "look": 2, "pos": [LEG, WALK, -13.5]})
	k.light(-3.0, 3.0, -4.4, ORANGE, 10.0, 3.2)
	k.light(11.4, 3.0, -5.6, GREEN, 10.0, 3.2)
	k.light(LEG, 4.6, -13.5, VIOLET, 13.0, 3.0)
	k.light(25.5, 3.2, -21.0, ORANGE, 11.0, 3.4)   # (where the demons start)
	k.light(27.6, 2.8, -28.5, VIOLET, 9.0, 2.4)
	# neon on the shops: [shop, kind, look, x, y, z in the shop's own metres, scale]
	for g: Array in [["laundry", "neon_sign", 2, 0.0, 4.15, 5.52, 0.9], ["music", "neon_blade", 3, 5.4, 2.7, 4.7, 1.0], ["demon", "neon_blade", 4, -5.4, 2.6, 4.72, 1.0],
			["computer", "neon_blade", 5, 4.4, 2.35, 4.05, 0.9], ["butcher", "neon_blade", 6, 5.4, 3.0, 5.55, 0.9], ["cafe", "neon_sign", 1, 0.0, 3.95, 4.52, 1.0],
			["corner", "neon_blade", 0, 4.4, 2.7, 4.17, 1.0], ["corner", "neon_sign", 0, 0.0, 5.1, 4.09, 1.0], ["pawn", "neon_blade", 7, -4.4, 2.35, 4.05, 0.9], ["pawn", "neon_sign", 7, 0.0, 5.0, 4.14, 1.0]]:
		var q: Array = SHOPS[g[0]]
		var at := Vector3(q[2], 0, q[3]) + Basis(Vector3.UP, deg_to_rad(q[4])) * Vector3(g[3], g[4], g[5])
		k.pieces.append({"type": "building", "kind": g[1], "look": g[2], "pos": [snappedf(at.x, 0.01), g[4], snappedf(at.z, 0.01)], "rot": [0, q[4], 0], "size": [g[6], g[6], g[6]]})


func _cars() -> void:
	for c: Array in [["car_taxi", -15.0, 4.5, 270], ["car_hatchback", 26.4, 4.5, 270], ["car_sedan", -15.6, 10.5, 90], ["car_stationwagon", 13.0, 4.5, 270],
			["car_bus_angel", 23.0, 10.2, 90], ["car_police", 1.6, -8.4, 0], ["car_pickup", 7.3, -18.2, 180], ["car_sedan", 1.7, -24.6, 0]]:
		M(c[0], c[1], c[2], c[3], {"y": ROAD, "lights": true})
	M("car_motorcycle", 11.0, 10.9, 60, {"y": ROAD, "lights": true})


func _walks() -> void:
	# outside the music store: what did not fit inside
	P("band_bassdrum", -13.7, 1.0, 20, WALK)
	P("band_tuba", -6.6, 0.9, 340, WALK)
	P("band_organ", -4.6, 0.7, 0, WALK)
	# (Dec 27: and the crates it all came in, a way up to the awning's keys with plain jumps: one, two, three high; at the other end the blade sign is in the way)
	for c: Array in [[-14.96, 1.25, [2, -3, 4]], [-14.94, 2.06, [-2, 3]], [-14.13, 2.08, [5]]]:
		for i in c[2].size():
			k.m("dungeon/box_small", c[0], c[1], c[2][i], {"loose": true, "y": WALK + 0.762 * i})
	for b: Array in [[-18.6, 1.7, 0], [-15.2, 13.9, 180], [0.0, 13.6, 180], [15.0, 1.6, 0], [10.6, -12.0, 270], [-2.0, -20.5, 90]]:
		P("city/bench", b[0], b[1], b[2], WALK)
	for b: Array in [[21.8, 1.3], [10.7, -9.6], [-27.4, 13.6]]:
		P("city/trash_A", b[0], b[1], -1, WALK)
	P("trash_can", 12.4, 13.5, -1, WALK)
	P("city/trash_B", -16.0, 1.4, -1, WALK)
	P("flower_pot_geraniums", -5.2, 14.4, -1, WALK)
	P("flower_pot_geraniums", -10.2, 14.4, -1, WALK)
	P("restaurant/chair_B", -10.6, 13.7, 160, WALK)
	P("restaurant/table_round_A_small", -11.8, 13.4, -1, WALK)
	P("city/box_A", 13.7, 14.4, 10, WALK)
	P("furniture/couch", 21.0, 14.0, 180, WALK)
	P("evil_pot_watchers", 13.6, 0.9, -1, WALK)
	P("evil_pot_watchers", 23.4, 0.9, -1, WALK)
	P("jack_o_lantern_grin", 16.0, 0.8, 0, WALK, {"state": 1})
	P("sport_bicycle", 11.0, 14.0, 90, WALK)
	M("firehydrant", -20.2, 2.3, 0, {"y": WALK})
	M("firehydrant", 10.0, -4.0, 0, {"y": WALK})
	k.b("sign_noparking", 27.4, 2.5, 0, {"look": 3, "y": WALK, "loose": true})
	k.b("sign_demons", -24.6, 12.5, 0, {"y": WALK, "loose": true})
	k.b("sign_oneway", 9.6, -11.2, 270, {"y": WALK, "loose": true})
	k.b("sign_deadend", -0.7, -17.6, 90, {"look": 3, "y": WALK, "loose": true})


func _alley() -> void:   # z -18 to -12, from the west buildings to the leg, and on past it to the east
	k.b("dumpster_open", -15.0, -12.2, 180, {"look": 0, "loose": true})
	k.take(-15.0, -12.2, 2.8, 2.0)
	k.b("dumpster_open", -27.6, -14.4, 90, {"look": 1, "loose": true})
	k.take(-27.6, -14.4, 2.0, 2.8)
	k.b("dumpster_open", 20.4, -12.2, 180, {"look": 2, "loose": true})
	k.take(20.4, -12.2, 2.8, 2.0)
	M("dumpster", -8.6, -11.6, 180)
	M("dumpster", 27.6, -10.0, 270)
	for w: Array in [[-17.4, -12.0], [-12.6, -11.7], [-22.8, -14.2], [15.0, -12.4]]:
		P("wheelie_bin", w[0], w[1], 180)
	for w: Array in [[-18.6, -12.1], [-25.2, -13.6], [18.2, -12.2]]:
		P("trash_can", w[0], w[1])
	for w: Array in [[-10.9, -11.7], [-26.0, -16.9], [22.8, -12.0]]:
		P("trash_bag_pile", w[0], w[1])
	for w: Array in [["crate", -6.3, -11.2], ["crate", -4.9, -12.3], ["city/box_A", -20.2, -14.0], ["city/box_B", -18.8, -14.4], ["crate", 13.6, -12.8], ["restaurant/crate", 23.5, -17.2], ["city/box_A", 25.0, -18.3], ["barrel", 28.4, -20.0]]:
		P(w[0], w[1], w[2])
	for l: Array in [[-21.0, -13.4, ORANGE], [-12.0, -12.6, WARM], [-27.6, -9.0, GREEN], [-5.8, -13.2, CYAN], [17.0, -13.0, ORANGE], [26.0, -14.0, PINK]]:
		k.light(l[0], 2.8, l[1], l[2], 10.0, 4.2)


func _lot() -> void:   # the back lot: wrecks, a demon bus that will not start
	for i in 5:
		k.g("parking_spot", -26.4 + i * 3.2, -26.6, 3.2, 5.4, {"y": -0.07})
	M("car_wreck_front", -26.4, -26.4, 6)
	M("car_wreck_old", -20.0, -26.8, 182)
	M("car_wreck_side", -13.6, -26.2, 352)
	M("car_bus_demon", -9.0, -20.6, 78)
	M("car_wreck_burnt", -20.6, -19.6, 74)
	for w: Array in [["tool_box", -17.6, -24.4], ["trash_can", -22.0, -28.8], ["city/box_A", -16.6, -28.2], ["barrel", -28.2, -22.4], ["tnt_crate", -23.4, -22.0], ["tool_anvil", -16.8, -21.8],
			["city/trash_A", -11.0, -28.4], ["crate", -7.2, -27.6], ["crate", -6.0, -27.0], ["trash_bag_pile", -28.0, -19.6], ["sport_basketball", -15.4, -23.0], ["wheelie_bin", -4.6, -28.6]]:
		P(w[0], w[1], w[2])
	k.b("hoop_pole", -15.2, -29.6, 0, {"loose": true, "look": 1})
	M("streetlight_flicker", -23.4, -29.2, 90)
	M("streetlight", -9.6, -24.0, 0)
	for l: Array in [[-24.0, -24.0, CYAN], [-12.0, -25.4, WARM], [-17.0, -17.6, VIOLET]]:
		k.light(l[0], 3.4, l[1], l[2], 13.0, 4.0)


func _south() -> void:   # the service lane behind the south shops
	k.b("dumpster_open", -12.6, 27.6, 0, {"look": 3, "loose": true})
	k.take(-12.6, 27.6, 2.8, 2.0)
	M("dumpster", 11.6, 26.0, 0)
	for w: Array in [["wheelie_bin", -10.0, 27.2], ["wheelie_bin", 6.8, 26.0], ["trash_can", -4.4, 26.6], ["trash_bag_pile", 1.4, 26.2], ["crate", 14.4, 25.6], ["crate", 15.5, 26.0], ["city/box_A", 19.6, 26.0],
			["restaurant/crate_potatoes", -6.6, 27.0], ["city/box_B", 21.0, 26.4], ["barrel", 25.0, 24.4], ["trash_can", -28.8, 24.0], ["city/trash_A", 9.4, 22.4]]:
		P(w[0], w[1], w[2])
	for l: Array in [[-14.2, 24.0, PINK], [-1.0, 27.0, WARM], [9.8, 24.0, CYAN], [20.0, 26.5, ORANGE], [-28.4, 22.0, GREEN], [27.0, 25.4, VIOLET], [-21.0, 28.8, WARM]]:
		k.light(l[0], 2.8, l[1], l[2], 10.0, 4.2)
	# more of the same as scenery, so a bin or a box is never the only one
	for w: Array in [["dungeon/crates_stacked", 3.4, 26.4, 0], ["dungeon/crates_stacked", 23.0, 25.4, 20], ["city/box_A", 18.6, 26.6, 40], ["city/box_B", 4.8, 26.8, 10], ["city/trash_A", -8.4, 27.4, 0],
			["dungeon/crates_stacked", -28.6, 26.6, 0], ["city/box_A", -24.0, 28.9, 15], ["dungeon/crates_stacked", 28.2, -17.4, 10], ["city/box_A", 24.6, -25.6, 30], ["dungeon/crates_stacked", -24.4, -15.4, 80],
			["city/trash_A", 21.4, -17.6, 0], ["city/box_B", -10.2, -15.6, 25]]:
		k.m(w[0], w[1], w[2], w[3], {"loose": true})
		k.take(w[1], w[2], 1.4, 1.4)
	k.starts(Vector2(-27.8, 7.5), Vector2(26.0, -24.0))
