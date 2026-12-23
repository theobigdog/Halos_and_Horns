# Writes the "ash daylight" starter map (Ted, Dec 22: L3 "as-is", a small map round the Darkhouse), a rough layout for Ted
# and Sara to change in Creative. Headless:
#   godot --headless -s res://tools/make_ash_map.gd            -> .ted_notes/running/ash_daylight_starter.json
#   godot --headless -s res://tools/make_ash_map.gd -- --out=<path>
# North is -z. Every place and number is a first guess. Nothing here is used by the game itself.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")

const MapEdge = preload("res://scripts/map_edge.gd")

const HALF := 42.0            # 84 m across, for the island to fit in (the island itself: about 3,800 m2, where the first, square one had 5,476)
# The island (Ted, Dec 22, from the previews: "Build it"): how far out its brink is by angle (0 = east, 90 = south): three
# bays, and headlands between. [degrees, metres in (-) or out, how wide in degrees]
const ISLE := 36.0
const BUMPS := [[67.0, -10.0, 8.5], [122.0, -11.0, 9.5], [-109.0, -9.5, 8.5], [-62.0, -3.5, 9.0], [-160.0, -4.0, 7.0],
	[92.0, 3.0, 12.0], [30.0, 2.0, 16.0], [-140.0, 3.5, 12.0], [-86.0, 1.5, 9.0]]
const POINTS := 180           # corners of the outline saved in the map
const WALL_IN := 0.3          # the wall stands this far in from the brink (ash_isle.gd BRINK)
const PILLAR_IN := 2.7        # a leaning pillar's middle is at least this far in: at 1.7 its overhang came to 10 to 40 cm of the wall (a notch angels stuck in)
const TREE := Vector2(3, -3)
const DARKHOUSE := Vector2(-23, -19)
const CELL := 0.5
const PATH_W := 1.55          # half a path's width
const LAVA_W := 1.5           # how far the lava spills past a path's edge, at most
const FLOOR := "#5d5e66"      # the dark fitted slabs between the paths (crazy paving, tinted)
# the flagstone paths, as lines of points [x, z]
const PATHS := [
	[[0, 34], [-1, 26], [2, 18], [-2.5, 11], [-8, 5.5], [-10.5, -3], [-8.5, -12], [-2, -18.5], [2, -28]],   # south to north, west of the tree
	[[2, 18], [9.5, 11.5], [13.5, 3], [12.5, -7], [6.5, -15], [-2, -18.5]],                                 # round the tree's east side
	[[-10.5, -3], [-16, -5], [-21.5, -7], [-23, -12.5]],                                                 # to the Darkhouse's door
	[[-2.5, 11], [-11, 13], [-19, 10.5], [-27, 14], [-31, 6], [-29, -3], [-21.5, -7]],                       # the west loop
	[[13.5, 3], [21, 5], [28, 0.5], [29, -10], [23.5, -20], [13, -24], [2, -28]],                            # the east loop
	[[9.5, 11.5], [16, 18.5], [24, 22], [30, 15], [28, 0.5]],                                               # the south-east loop
]

var pieces := []
var lines := []      # each path, sampled every ~0.4 m
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	var out := "res://.ted_notes/running/ash_daylight_starter.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	noise.seed = 1222
	noise.frequency = 0.16
	rng.seed = 1222
	for p: Array in PATHS:
		lines.append(_curve(p))
	pieces.append({"type": "angel_spawn", "pos": [0, 0.12, 33]})
	pieces.append({"type": "demon_spawn", "pos": [2, 0.12, -30]})
	_grounds()
	_landmarks()
	_slabs()
	_plants()
	_props()
	var outline := []
	for i in POINTS:
		outline.append((_brink(TAU * i / POINTS) - WALL_IN) / HALF)
	var m := {"format": 1, "name": "Ash Daylight (starter)", "author": "Halos & Horns", "size": HALF, "ceiling": 26,
			"ground_color": "#6b625e", "wall_color": "#7d726c", "random_props": 30, "time": "day", "weather": "cloudy",
			"backdrop": "ash_day", "cycle": 0, "outline": outline, "pieces": pieces}
	var clean: Dictionary = MapData.clean(m)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.get_base_dir()))
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(MapData.to_text(clean))
	f.close()
	print("wrote %s: %d pieces (%d asked for), %d m across" % [out, clean["pieces"].size(), pieces.size(), int(HALF * 2)])
	quit()


# ---------------------------------------------------------------- the island

func _brink(a: float) -> float:
	var v := ISLE
	for b: Array in BUMPS:
		var d := rad_to_deg(angle_difference(deg_to_rad(b[0]), a)) / float(b[2])
		v += float(b[1]) * exp(-0.5 * d * d)
	return v + 0.7 * sin(5.0 * a + 1.0) + 0.6 * sin(9.0 * a + 2.3) + 0.35 * sin(19.0 * a)


# Metres past the brink (minus: on the island).
func _past(x: float, z: float) -> float:
	var a := atan2(z, x)
	var s := (_brink(a + 0.01) - _brink(a - 0.01)) / 0.02 / _brink(a)
	return (Vector2(x, z).length() - _brink(a)) / sqrt(1.0 + s * s)


# The spot `back` metres in from the brink at `deg` degrees.
func _by_edge(deg: float, back: float) -> Vector2:
	var a := deg_to_rad(deg)
	var t := Vector2.from_angle(a + 0.01) * _brink(a + 0.01) - Vector2.from_angle(a - 0.01) * _brink(a - 0.01)
	return Vector2.from_angle(a) * _brink(a) - Vector2(t.y, -t.x).normalized() * back


# ---------------------------------------------------------------- helpers

func _curve(p: Array) -> PackedVector2Array:
	var v := []
	for q: Array in p:
		v.append(Vector2(q[0], q[1]))
	var out := PackedVector2Array()
	for i in v.size() - 1:
		var a: Vector2 = v[maxi(i - 1, 0)]
		var d: Vector2 = v[mini(i + 2, v.size() - 1)]
		var n := maxi(int(v[i].distance_to(v[i + 1]) / 0.4), 2)
		for k in n:
			out.append(v[i].cubic_interpolate(v[i + 1], a, d, float(k) / n))
	out.append(v[-1])
	return out


# Metres from the nearest path's middle.
func _to_path(p: Vector2) -> float:
	var best := 99.0
	for l: PackedVector2Array in lines:
		for q in l:
			best = minf(best, p.distance_to(q))
	return best


func _b(kind: String, x: float, z: float, yaw := 0.0, y := 0.0, look := 0, scale := Vector3.ONE) -> void:
	# (what the square map had out where the lava is now is left out)
	if _past(x, z) > (-PILLAR_IN if kind.begins_with("stone_pillar") else -2.9 if kind.begins_with("slab_ledge") else -1.9):
		return
	var p := {"type": "building", "kind": kind, "look": look, "pos": [x, y, z], "rot": [0, yaw, 0]}
	if scale != Vector3.ONE:
		p["size"] = [scale.x, scale.y, scale.z]
	pieces.append(p)


func _prop(type: String, x: float, z: float, yaw := 0.0, y := 0.0) -> void:
	if _past(x, z) > -1.5:
		return
	pieces.append({"type": "prop", "prop": type, "pos": [x, y, z], "rot": [0, yaw, 0]})


func _ground(kind: String, y: float, cells: String, color := "#ffffff", edge := 0.35, smooth := 0.6) -> void:
	var p := {"type": "ground", "look": GroundBlock.KINDS.keys().find(kind), "pos": [0, y, 0], "size": [HALF * 2, 0.1, HALF * 2], "color": color}
	if cells != "":
		p["cells"] = cells
		p["cell"] = CELL
		p["edge"] = edge
		p["smooth"] = smooth
	pieces.append(p)


# ---------------------------------------------------------------- the ground

# Dark fitted slabs over the whole floor, lava spilling out beside the paths, and the flagstones on top. The tops are 3, 6 and 10 cm
# up: never two in one plane.
func _grounds() -> void:
	var n := int(HALF * 2 / CELL)
	var flags := PackedStringArray()
	var lava := PackedStringArray()
	var paving := PackedStringArray()
	for cz in n:
		var fr := ""
		var lr := ""
		var pr := ""
		for cx in n:
			var p := Vector2((cx + 0.5) * CELL - HALF, (cz + 0.5) * CELL - HALF)
			var d := _to_path(p)
			var w := PATH_W + noise.get_noise_2d(p.x * 1.7, p.y * 1.7) * 0.7
			var e := _past(p.x, p.y)
			var inside := d < w and e < -2.0
			pr += "1" if e < 0.1 else "0"
			var spill := noise.get_noise_2d(p.x + 90.0, p.y) * 2.6 + 0.35   # (-: none here; up to LAVA_W and more in pools)
			fr += "1" if inside else "0"
			lr += "1" if (d < w + minf(spill * LAVA_W, 3.4) or _round_tree(p)) and e < -3.5 else "0"   # (under the flags too)
		flags.append(fr)
		lava.append(lr)
		paving.append(pr)
	_ground("crazy", -0.07, "/".join(paving), FLOOR, 0.0, 1.5)
	_ground("lava_pool" if GroundBlock.KINDS.has("lava_pool") else "lava_flags", -0.04, "/".join(lava), "#ffffff", 0.25, 1.5)
	_ground("lava_flags", 0.0, "/".join(flags))


# ---------------------------------------------------------------- what stands on it

func _landmarks() -> void:
	_b("stone_tree", TREE.x, TREE.y, 20)
	_b("darkhouse", DARKHOUSE.x, DARKHOUSE.y, 0, 0.0, 2)   # (its door faces +z, down its own path)
	pieces[-1]["gloom"] = true   # ("Drinks daylight": its beam is a circling shaft of night. Ted, Dec 22)
	# leaning pillars: one close by the south path as in the picture, the rest as signposts at the bends
	for p: Array in [[12.5, 16.5, 200], [-15.5, 6.5, 20], [18.5, -3, 150], [-4.9, -23.9, 80], [27, -27, 240], [-33, 20, 40]]:
		_b("stone_pillar_leaning", p[0], p[1], p[2])


func _slabs() -> void:
	# ledges: [kind, x, z, turn]. Steps up run low (0.9 m, a jump), mid (1.8), and the high ones (3.4) are reached from a mid
	for l: Array in [
			# the terrace right of the south path (the picture's foreground right)
			["low", 7.5, 19.5, 28], ["low", 12.5, 22.5, 28], ["mid", 9.5, 23.2, 28], ["low", 19, 12.5, -30], ["mid", 21.5, 15.5, -30],
			# the west terrace, over the west loop
			["low", -8.5, 18.5, -12], ["mid", -13, 20.5, -12], ["high", -17.5, 22, -12], ["low", -20, 4, 60], ["mid", -23.5, 2, 60],
			# behind the tree, the north ledges
			["low", 10.5, -19.5, 40], ["mid", 15, -17, 40], ["high", 19, -13.2, 40], ["low", -5.5, -23, 8], ["mid", -10.5, -25.5, 8],
			# the east side
			["low", 21, -2.5, 95], ["mid", 24.5, -6, 95], ["high", 33.5, -4, 90], ["low", 33.5, 5, 90],
			# the edges
			["mid", 9, -32.5, 0], ["high", 15.5, -32.5, 4], ["high", -33.5, -10, 88], ["mid", -33.3, 0, 92], ["high", 33.5, 24, 90], ["mid", 26, 30, -20],
			["high", -20, 32.5, 6], ["mid", -13.5, 33, 0], ["low", 9, 31.5, 10]]:
		_b("slab_ledge_" + str(l[0]), l[1], l[2], l[3])
	# what marks the edge from across the map: ledges and pillars on the headlands beside each bay [degrees round, metres in]
	for l: Array in [["high", 82, 3.4], ["mid", 50, 3.4], ["high", 106, 3.4], ["mid", 140, 3.4], ["high", -124, 3.3], ["mid", -95, 3.3],
			["high", 8, 3.3], ["mid", 17, 3.3], ["high", -45, 3.3], ["mid", -28, 3.3], ["high", 176, 3.3], ["mid", -152, 3.3]]:
		var q := _by_edge(l[1], l[2])
		_b("slab_ledge_" + str(l[0]), q.x, q.y, 90.0 - float(l[1]) + rng.randf_range(-12, 12))
	for deg: float in [57, 77, 111, 133, -99, -119, -54, -8, 160, 28, -168]:
		var q := _by_edge(deg, PILLAR_IN + 0.05)
		_b("stone_pillar_leaning", q.x, q.y, rng.randf() * 360.0)
	for l: Array in [[-6, 25, 20], [9.2, 4.6, 100], [-15, -11.5, 200], [19.5, 27, 60], [-25.5, 21, 300], [21, -26.5, 140], [-15, -31, 80],
			[31.5, -19, 20], [-31, 28, 160], [17.5, 7.8, 250], [-28.5, -29, 45]]:
		_b("slab_mound_large", l[0], l[1], l[2])
	for l: Array in [[4.9, 3.9, 20], [-3.6, -1.2, 100], [1.2, -9.6, 60], [9.6, -4.8, 150],   # (round the tree, between its hollows' ways out)
			[-4.2, 6.2, 30], [9.2, -8.8, 130], [-3.8, -9.5, 210], [2.5, 13.2, 10], [-6.5, 15, 70], [5, 24.5, 160],
			[-14.2, 9.6, 40], [-24.5, 9, 110], [-26.5, -5.2, 20], [-18.4, -13.5, 75], [-29, -15, 140], [-6.2, -29.5, 30], [7, -23.5, 100],
			[25.5, -14.5, 60], [16.5, -1.5, 20], [24.5, 8.5, 140], [17, 24, 80], [33, 12, 10], [-33, 12, 60], [-22, 26, 20], [4, 30, 45], [27.5, 19, 130]]:
		_b("slab_mound_small", l[0], l[1], l[2], 0.0, 0, Vector3.ONE * rng.randf_range(0.85, 1.25))


# Flame-grass along the lava's edges, and burnt saplings.
func _plants() -> void:
	var put := PackedVector2Array()
	for i in 4000:
		if put.size() >= 95:
			break
		var p := Vector2(rng.randf_range(-HALF + 2.5, HALF - 2.5), rng.randf_range(-HALF + 2.5, HALF - 2.5))
		var d := _to_path(p)
		var spill := noise.get_noise_2d(p.x + 90.0, p.y) * 2.6 + 0.35
		if (d < PATH_W + 0.45 or d > PATH_W + minf(spill * LAVA_W, 3.4) + 0.5) and not _round_tree(p):   # (on the lava beside the stones)
			continue
		var near := false
		for q in put:
			near = near or p.distance_to(q) < 1.9
		if near:
			continue
		put.append(p)
		_b("flame_grass_strip" if put.size() % 3 == 0 else "flame_grass", p.x, p.y, rng.randf() * 360.0, 0.05, 0, Vector3.ONE * rng.randf_range(0.85, 1.3))


# Things to be, in the places you'd hide them: mostly by the slabs, a few out in the open.
func _props() -> void:
	for p: Array in [
			# among the tree's roots and round it
			["halloween/skull", 0.2, 2.4, 20], ["barrel", 7.4, -0.6, 0], ["halloween/ribcage", 5.8, 1.9, 70], ["halloween/skull_candle", -1.5, -4.0, 200], ["crate", 4.4, -8.3, 15],
			["dungeon/barrel_small", 6.6, -6.2, 0],
			# the south path and its terrace
			["halloween/lantern_standing", -3.2, 21.5, 0], ["halloween/gravestone", 5.4, 14.6, -20], ["halloween/gravemarker_A", 4.2, 15.6, 10], ["halloween/coffin", -6.6, 21.8, 60],
			["barrel", 12.6, 19.4, 0], ["dungeon/box_small", 11.7, 19.0, 30], ["med_handcart", -3.8, 28.6, 130], ["med_casks", 14.8, 25.3, 20],
			# the west loop
			["tool_anvil", -14.0, 16.6, 40], ["med_workbench", -16.6, 17.4, 170], ["tool_grindstone", -12.2, 16.9, 20], ["halloween/grave_A", -28.8, 18.2, 20], ["halloween/gravestone", -26.4, 17.6, 0],
			["halloween/gravemarker_B", -30.4, 17.2, -12], ["halloween/bone_C", -27.5, 9.6, 50], ["med_cage", -26.6, 0.0, 30], ["dungeon/chest", -33.2, 4.6, 90],
			# the Darkhouse's yard
			["dungeon/barrel_large", -17.2, -17.6, 0], ["crate", -17.0, -20.2, 10], ["dungeon/box_large", -28.6, -20.4, 40], ["halloween/skull", -20.0, -11.4, 160], ["med_candles", -26.2, -11.6, 0],
			["halloween/shrine_candles", -30.2, -24.4, 45], ["weaponrack_armed", -16.4, -23.6, 250],
			# north
			["halloween/coffin_decorated", 4.8, -26.4, 80], ["dungeon/keg", -8.4, -21.2, 30], ["barrel", 12.6, -21.6, 0], ["dungeon/trunk_medium_A", 13.6, -21.0, 40], ["bookshelf_low_hell", 9.4, -28.6, 10],
			["med_throne", -11.4, -29.6, 10], ["halloween/ribcage", -1.6, -31.6, 120],
			# east
			["powder_keg", 23.4, -1.6, 0], ["crate", 24.8, 2.8, 20], ["crate", 25.6, 3.4, 60], ["halloween/lantern_standing", 30.8, -7.6, 0], ["tool_sawhorse", 26.4, -23.2, 60], ["med_wheel", 29.8, -14.8, 30],
			["halloween/gravestone", 18.4, -22.8, 30], ["dungeon/table_medium_broken", 31.6, 9.0, 80], ["dungeon/stool", 30.4, 9.8, 0], ["med_sack", 22.0, 18.8, 0], ["med_scarecrow", 30.6, 20.4, 220],
			["halloween/skull", 20.4, 19.8, 200], ["med_dummy", 24.0, 26.8, 160]]:
		if load("res://scripts/prop_library.gd").type_names().has(p[0]):
			_prop(p[0], p[1], p[2], p[3])
		else:
			print("no such prop: ", p[0])


# Pools of lava in a broken ring round the tree's foot (the picture's tree stands in them).
func _round_tree(p: Vector2) -> bool:
	var r := p.distance_to(TREE) + noise.get_noise_2d(p.x * 2.0, p.y * 2.0 + 40.0) * 1.5
	return r > 5.6 and r < 7.6 and noise.get_noise_2d(p.x * 0.8 + 11.0, p.y * 0.8) > -0.02
