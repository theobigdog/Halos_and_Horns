# Lays out the lava swamp's starter map (Ted, Dec 22: a SMALL one, 76 m across) and saves it as
# .ted_notes/running/lava_swamp_starter.json (git-ignored, like every note of Ted's), never into the maps folder:
#   godot --headless -s res://tools/swamp_starter.gd
# The great stump on an island in the middle, cracked causeways and a bone bridge over the lava to the bank all round, ribs over the front
# way in, a rib cage to walk under, a skull to crawl into, heaps, burnt trees, and small things to be. Every place is a first guess.
extends SceneTree

const Terrain = preload("res://scripts/terrain.gd")
const MapData = preload("res://scripts/map_data.gd")
const HB = preload("res://scripts/hollow_buildings.gd")
const OUT := "res://.ted_notes/running/lava_swamp_starter.json"
const HALF := 38.0
const LAVA := -0.55
const ISLE := 14.5                 # the stump's island (m from the middle)
const BANK := 11.0                 # how far in from the walls the bank comes, about
# causeways: [from the island, a point it bends through, to the bank], half as wide as the last number
const WAYS := [
	[Vector2(0.5, 13), Vector2(1.6, 21), Vector2(-0.5, 31), 1.9],
	[Vector2(-13, -1), Vector2(-21, -4.5), Vector2(-31, -3), 5.0],
	[Vector2(-6, -12), Vector2(-10.5, -20), Vector2(-9, -31), 1.6],
	[Vector2(13, 3), Vector2(20, 6.5), Vector2(31, 5), 1.8],
]
# small islands: [middle, how far round]
const ISLETS := [[Vector2(-16.5, 17.5), 3.6], [Vector2(20.5, 19), 3.2], [Vector2(6.5, -22.5), 3.0], [Vector2(-22, -16.5), 2.8],
		[Vector2(27, 13), 6.0], [Vector2(22, -19), 5.5], [Vector2(14.8, -22.6), 3.6]]     # (under the skull; under the backbone and what fell off it; the bone bridge's far end)
# rises: [middle, how far round, how high]
const RISES := [[Vector2(-31, 28), 8.0, 1.7], [Vector2(31, 27), 7.0, 1.4], [Vector2(29, -27), 9.0, 2.0], [Vector2(-30, -27), 7.5, 1.5], [Vector2(32, -8), 5.0, 0.9], [Vector2(-32.5, 10), 5.5, 1.1]]

var wob := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var t := {}
var h: PackedFloat32Array
var pieces := []
var taken := []        # [where (x, z), how far round it is spoken for]


func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


# m inside the land's edge (less than 0: out in the lava)
func _land(p: Vector2) -> float:
	var n := wob.get_noise_2d(p.x, p.y)
	var d := ISLE - p.length() + n * 3.2
	var edge := HALF - maxf(absf(p.x), absf(p.y))
	var corner := smoothstep(30.0, 46.0, p.length()) * 5.0
	d = maxf(d, BANK - edge + n * 6.0 + corner - 2.0)
	d = maxf(d, 5.0 - edge)
	for w: Array in WAYS:
		d = maxf(d, w[3] - minf(_seg(p, w[0], w[1]), _seg(p, w[1], w[2])) + n * 1.1)
	for i: Array in ISLETS:
		d = maxf(d, i[1] - p.distance_to(i[0]) + n * 2.2)
	return d


func _shape(p: Vector2) -> float:
	var y := 0.0
	for r: Array in RISES:
		y += r[2] * smoothstep(1.0, 0.0, p.distance_to(r[0]) / r[1])
	y += maxf(wob.get_noise_2d(p.x * 2.3 + 50.0, p.y * 2.3), -0.1) * 0.55 * smoothstep(10.0, 14.0, p.length())
	y *= smoothstep(0.0, 4.0, HALF - maxf(absf(p.x), absf(p.y)))
	return lerpf(LAVA - 0.4, y, smoothstep(-1.1, 1.1, _land(p)))


func _y(x: float, z: float) -> float:
	return maxf(Terrain.height_at(t, h, x, z), LAVA)


func _put(kind: String, x: float, z: float, yaw := 0.0, k := 1.0, look := 0, room := -1.0, sink := 0.0) -> void:
	var p := {"type": "building", "kind": kind, "pos": [x, snappedf(_y(x, z) - sink, 0.01), z], "rot": [0, yaw, 0]}
	if k != 1.0:
		p["size"] = [k, k, k]
	if look > 0:
		p["look"] = look
	pieces.append(p)
	if room >= 0.0:
		taken.append([Vector2(x, z), room])


func _prop(id: String, x: float, z: float, yaw := -1.0, y := -99.0) -> void:
	pieces.append({"type": "prop", "prop": id, "pos": [snappedf(x, 0.01), snappedf(y if y > -90.0 else _y(x, z), 0.01), snappedf(z, 0.01)], "rot": [0, snappedf(yaw if yaw >= 0.0 else rng.randf() * 360.0, 1.0), 0]})
	taken.append([Vector2(x, z), 0.9])


# A few of these round a spot, on firm ground and clear of everything else.
func _round(ids: Array, x: float, z: float, r0: float, r1: float) -> void:
	for id: String in ids:
		for tries in 40:
			var a := rng.randf() * TAU
			var p := Vector2(x, z) + Vector2(cos(a), sin(a)) * rng.randf_range(r0, r1)
			if maxf(absf(p.x), absf(p.y)) > HALF - 1.2 or _land(p) < 0.9:
				continue
			var ok := true
			for q: Array in taken:
				if (q[0] as Vector2).distance_to(p) < q[1] + 0.35:
					ok = false
			if ok:
				_prop(id, p.x, p.y)
				break


func _initialize() -> void:
	rng.seed = 1222
	wob.seed = 9
	wob.frequency = 1.0 / 13.0
	wob.fractal_octaves = 3
	t = Terrain.flat("swamp", HALF)
	t["water"] = LAVA
	t["seed"] = 1222
	var n := int(t["n"])
	var step := float(t["step"])
	var o := -(n - 1) * step * 0.5
	h = PackedFloat32Array()
	h.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = _shape(Vector2(o + i * step, o + j * step))
	# (where only two opposite corners of a square stand out of the lava, the ground drew as a thin straight sliver across
	# it: the lower of the two goes under)
	for again in 3:
		for j in n - 1:
			for i in n - 1:
				var q := [j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i]
				var out := q.filter(func(k): return h[k] > LAVA)
				if out.size() == 2 and (q.find(out[1]) - q.find(out[0])) == 2:
					h[out[0] if h[out[0]] < h[out[1]] else out[1]] = LAVA - 0.15
	t = Terrain.settle(t, h)
	h = Terrain.unpack(t)
	_put("swamp_stump", 0, 0, 0, 1.0, 0, 9.0)
	# ribs over the front way in, two pairs, the far ones bigger
	for e: Array in [[17.5, 1.15, 4.3], [23.0, 1.3, 4.9], [28.5, 1.45, 5.5]]:
		_put("bone_rib", 1.2 - e[2], e[0], 4, e[1], 0, 1.2, 0.75 * e[1])
		_put("bone_rib", 1.0 + e[2], e[0] + 0.4, 184, e[1], 0, 1.2, 0.75 * e[1])
	_put("bone_ribcage", -23.5, -4.2, 82, 1.0, 1, 1.0, 0.05)
	_put("bone_skull", 26.5, 13.5, -112, 1.0, 0, 4.4, 0.1)
	_put("bone_spine", 24.0, -17.5, 205, 1.15, 0, 3.0)
	_put("bone_spine", -27.0, 24.5, 40, 0.85, 2, 2.5)
	_put("bone_heap", -16.5, 17.5, 30, 0.9, 1, 3.2, 0.05)
	_put("bone_heap", 12.0, -31.5, 200, 1.0, 0, 3.6, 0.05)
	_put("bone_heap", 33.0, -4.0, 270, 0.8, 3, 3.0, 0.05)
	_put("bone_bridge", 10.4, -16.2, 147, 1.0, 0, 3.0)
	_put("bone_rib", 20.5, 19.0, 130, 1.0, 3, 1.4, 0.8)
	_put("bone_rib", -22.0, -16.5, 300, 1.15, 2, 1.4, 0.9)
	_put("bone_rib", 6.0, -23.5, 20, 0.8, 1, 1.0, 0.6)
	for e: Array in [["snag", -12.0, 31.0, 20, 1.0, 0], ["snag", 33.0, 33.0, 160, 1.15, 0], ["snag", -34.0, -14.0, 250, 1.1, 2], ["snag", 16.0, -34.5, 75, 0.9, 0], ["snag", 34.0, 4.0, 300, 0.95, 1], ["snag", -33.5, 33.0, 100, 1.2, 0],
			["snag", 14.5, 12.5, 10, 0.75, 0], ["split", 16.5, 29.5, 200, 1.0, 0], ["split", -33.0, 3.5, 90, 1.1, 0], ["split", 33.5, -33.0, 320, 1.2, 0], ["split", -22.5, -33.5, 30, 0.95, 2], ["split", -11.5, 9.0, 140, 0.7, 1],
			["stump", 21.5, 33.0, 40, 1.0, 0], ["stump", -32.5, -22.0, 200, 1.1, 0], ["stump", 9.0, -10.8, 80, 0.9, 1], ["stump", -20.0, 33.0, 310, 1.0, 2], ["stump", 34.0, -15.5, 130, 1.0, 0], ["stump", -3.5, -33.0, 20, 0.9, 0], ["stump", 28.0, 24.0, 0, 0.85, 0]]:
		_put("swamp_tree_" + e[0], e[1], e[2], e[3], e[4], e[5], 1.9, 0.05)
	for e: Array in [[-5.6, 34.5, 0], [6.0, 34.5, 0], [-13.5, -29.5, 0], [-4.8, -29.0, 0], [31.5, 8.6, 0], [-30.5, -7.2, 0]]:
		_put("hell_brazier", e[0], e[1], e[2], 1.0, 0, 0.9)
	_put("pillory_cage", 10.5, 30.5, 200, 1.0, 0, 1.4)
	_put("pillory_cage", -28.5, -12.0, 60, 1.0, 0, 1.4)
	pieces.append({"type": "angel_spawn", "pos": [0, _y(0, 34.5) + 0.1, 34.5]})
	pieces.append({"type": "demon_spawn", "pos": [-9, _y(-9, -34) + 0.1, -34.0]})
	pieces.append({"type": "shrine", "pos": [30.5, _y(30.5, 20.0), 20.0]})
	taken.append([Vector2(0, 34.5), 3.2])
	taken.append([Vector2(-9, -34), 3.2])
	taken.append([Vector2(30.5, 20.0), 2.0])
	for w: Array in WAYS:      # (the ways themselves stay clear down the middle)
		for k in 9:
			taken.append([(w[0] as Vector2).lerp(w[1], k / 8.0), 0.55])
			taken.append([(w[1] as Vector2).lerp(w[2], k / 8.0), 0.55])
	# in the stump: in the niches, under the steps, on the ledge
	for e: Array in [["dungeon/barrel_small", -20, 3.5], ["halloween/skull_candle", -32, 2.6], ["med_cage", 178, 3.4], ["halloween/bone_C", 160, 2.4], ["dungeon/chest", 138, 3.3], ["halloween/ribcage", -60, 1.7], ["crate", 60, 2.6], ["dungeon/keg", 205, 2.7]]:
		var a := deg_to_rad(e[1])
		_prop(e[0], cos(a) * e[2], sin(a) * e[2], -1.0, 0.17)
	_prop("halloween/skull_candle", 2.75, 0.75, -1.0, 3.7)
	# small things to be, by the big ones
	_round(["dungeon/barrel_large", "crate", "halloween/gravestone", "halloween/skull", "med_wheel", "halloween/lantern_standing_gothic"], 0, 0, 9.5, 13.0)
	_round(["halloween/bone_A", "tool_anvil", "halloween/grave_B", "dungeon/barrel_small", "halloween/skull", "powder_keg"], 0, 0, 9.5, 13.0)
	_round(["halloween/skull", "halloween/bone_A", "halloween/ribcage", "halloween/bone_C"], -16.5, 17.5, 2.8, 5.0)
	_round(["halloween/coffin", "halloween/gravestone", "halloween/grave_A", "halloween/bone_A", "halloween/skull_candle"], 26.5, 13.5, 4.5, 8.0)
	_round(["barrel", "crate", "med_cage", "dungeon/keg", "bench"], -30, -3.0, 1.5, 6.5)
	_round(["halloween/ribcage", "halloween/skull", "med_handcart", "halloween/bone_C", "dungeon/barrel_large"], 12.0, -31.5, 3.6, 7.0)
	_round(["halloween/gravestone", "halloween/grave_A_destroyed", "halloween/gravemarker_A", "halloween/coffin_decorated", "halloween/lantern_standing_gothic"], 29, -26, 1.0, 6.0)
	_round(["halloween/gravemarker_B", "halloween/skull", "halloween/bone_A", "med_sack", "dungeon/table_medium_broken"], -29, 26, 2.0, 7.5)
	_round(["crate", "dungeon/barrel_small", "med_wheel", "med_bucket"], 20, 32, 2.0, 6.0)
	_round(["halloween/bench", "dungeon/barrel_large", "halloween/skull_candle", "med_cage"], -30, -28, 1.5, 7.0)
	_round(["barrel", "halloween/bone_C", "weapon_demon_blade", "dungeon/stool"], 33, -9, 2.0, 6.0)
	_round(["halloween/ribcage", "dungeon/chest", "med_banner", "crate"], -12, 32, 2.0, 7.0)
	_round(["evil_pot_gnasher", "evil_pot_watchers", "halloween/skull"], 6.5, -22.5, 0.8, 3.0)
	# cinder grass and grave fingers in tufts along the banks
	for i in 46:
		var p := Vector2(rng.randf_range(-36, 36), rng.randf_range(-36, 36))
		var d := _land(p)
		if d < 0.5 or d > 2.6 or p.length() < 10.0:
			continue
		var ok := true
		for q: Array in taken:
			ok = ok and (q[0] as Vector2).distance_to(p) > q[1] + 0.3
		if ok:
			_put("evil_grass_tall" if i % 3 else "evil_fingers", snappedf(p.x, 0.01), snappedf(p.y, 0.01), rng.randi() % 360, 1.0, 0, 0.5)
	var m := {"format": 1, "name": "Lava Swamp", "author": "Starter layout", "size": HALF, "ceiling": 30, "random_props": 0, "ground_color": "#4a4340", "wall_color": "#2c2624",
			"time": "day", "weather": "clear", "cycle": 0, "backdrop": "lava_swamp", "terrain": t, "pieces": pieces}
	var c: Dictionary = MapData.clean(m)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(c))
	f.close()
	var props := pieces.filter(func(p): return p["type"] == "prop").size()
	print("%d pieces, %d of them props; kept %d; land %s, backdrop %s" % [pieces.size(), props, c["pieces"].size(), c["terrain"].get("biome"), c["backdrop"]])
	quit()
