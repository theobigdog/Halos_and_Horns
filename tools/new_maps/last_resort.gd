# The Last Resort (new map, rough layout, Dec 23 2026): a small holiday island at noon where both sides take their time off. A hotel on a
# cloud with a pool and a slide, a foam party, a beach bar, a gift shop, a striped lighthouse, and a "hot tub" of lava in a corner.
#   godot --headless --path . -s res://tools/new_maps/last_resort.gd
# North is -z. Every place and number is a first guess.
extends SceneTree

const HALF := 38.0
const SAND := 0.68              # the beach's top (the sea lies at 0.46 round it: over the scenery's own sand past the walls)
const SEA := 0.46
const WADE := 3.0               # how far out you can wade: the wall
# how far out the shore is by bearing (0 = east, 90 = south): [degrees, metres in (-) or out, how wide in degrees]
const SHORE := 31.6
const BUMPS := [[98.0, -8.5, 17.0], [205.0, 2.6, 15.0], [150.0, 1.6, 12.0], [55.0, 2.6, 13.0], [-20.0, 1.6, 13.0], [-62.0, -2.4, 10.0], [178.0, -2.2, 8.0]]
const TUB := Vector2(24.6, -7.4)
const PARTY := Vector2(3.0, 5.4)
const POOL := Rect2(-5.0, -11.4, 10.0, 5.0)
var k
var noise := FastNoiseLite.new()


func shore(a: float) -> float:
	var v := SHORE
	for b: Array in BUMPS:
		var d := rad_to_deg(angle_difference(deg_to_rad(b[0]), a)) / float(b[2])
		v += float(b[1]) * exp(-0.5 * d * d)
	return v + 0.5 * sin(5.0 * a + 1.0) + 0.35 * sin(11.0 * a)


# Metres out to sea (minus: on land), about.
func out(x: float, z: float) -> float:
	return Vector2(x, z).length() - shore(atan2(z, x))


func paint(kind: String, y: float, thick: float, box: Rect2, is_in: Callable, more := {}, cell := 0.5) -> void:
	var rows := PackedStringArray()
	for j in int(round(box.size.y / cell)):
		var s := ""
		for i in int(round(box.size.x / cell)):
			s += "1" if is_in.call(box.position.x + (i + 0.5) * cell, box.position.y + (j + 0.5) * cell) else "0"
		rows.append(s)
	var d := {"y": y, "thick": thick, "cells": "/".join(rows), "cell": cell}
	d.merge(more, true)
	k.g(kind, box.get_center().x, box.get_center().y, box.size.x, box.size.y, d)


func seg(p: Vector2, l: Array) -> float:
	var best := 99.0
	for i in l.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])))
	return best


func _initialize() -> void:
	noise.seed = 5
	noise.frequency = 0.12
	var line := []
	for i in 180:
		var a := TAU * i / 180.0
		line.append(minf(shore(a) + WADE, (HALF - 0.4) / maxf(absf(cos(a)), absf(sin(a)))) / HALF)
	k = load("res://tools/new_maps/kit.gd").new("The Last Resort", HALF, 21, {"time": "day", "weather": "sunny_cloudy", "backdrop": "ocean", "sky": "high_noon",
			"ground_color": "#e8d3a0", "wall_color": "#e8d3a0", "outline": line})
	k.floors = func(x, z): return SAND if out(x, z) < -0.2 else SEA
	sea()
	grounds()
	buildings()
	party()
	tub()
	green()
	things()
	k.starts(Vector2(-16.5, 20.0), Vector2(9.0, -27.6))
	k.save("last_resort")
	quit()


func sea() -> void:
	# a turquoise bed and the water over it, out past the walls to the backdrop's own sea
	k.other({"type": "block", "pos": [0, 0.3, 0], "size": [300, 0.12, 300], "color": "#5cf7ee"})
	for i in 3:
		for j in 3:
			k.other({"type": "water", "pos": [(i - 1) * 100.0, SEA - 0.03, (j - 1) * 100.0], "size": [100, 0.06, 100]})


func grounds() -> void:
	var all := Rect2(-HALF, -HALF, HALF * 2, HALF * 2)
	paint("sand", 0.0, SAND, all, func(x, z): return out(x, z) < 0.0, {"edge": 1.2, "smooth": 2.0, "color": "#fff0cf"})
	# the wet sand the waves run over, and their foam
	paint("sand", 0.0, SEA + 0.05, all, func(x, z): return out(x, z) < 1.5, {"edge": 0.8, "smooth": 2.0, "color": "#f0dcb4"})
	var at := 0.0
	var nr := 0
	while at < TAU:
		var wide: float = [0.35, 0.5, 0.3, 0.45, 0.6, 0.32, 0.42][nr % 7]
		var far: float = 0.85 + 0.25 * sin(at * 11.0)
		var step := 0.075 + 0.02 * (nr % 4)
		var p := Vector2.from_angle(at) * (shore(at) + far)
		var q := Vector2.from_angle(at + step) * (shore(at + step) + 0.85 + 0.25 * sin((at + step) * 11.0))
		var c0 := (p + q) * 0.5
		if nr % 11 != 7:      # (a gap here and there)
			k.g("foam_falls", c0.x, c0.y, p.distance_to(q) + 0.35, wide, {"y": SEA - 0.03, "thick": 0.09, "yaw": -rad_to_deg((q - p).angle())})
		at += step
		nr += 1
	# lawns under the palms: round the hotel, the lighthouse and behind the bar
	paint("grass", SAND - 0.06, 0.11, all, func(x, z):
		var n := noise.get_noise_2d(x, z) * 5.0
		var p := Vector2(x, z)
		if out(x, z) > -3.2 or p.distance_to(TUB) < 6.6:
			return false
		return p.distance_to(Vector2(0, -21)) + n < 14.5 or p.distance_to(Vector2(-23, -9)) + n < 7.0 or p.distance_to(Vector2(22, 9)) + n < 8.0 or p.distance_to(Vector2(-22, 6)) + n < 7.0
		, {"color": "#c9ff9a", "edge": 0.6, "smooth": 1.5, "grow": 3})
	# paths: from the hotel to the party, the bar, the shop, the lighthouse and the tub
	var ways := [[Vector2(0, -13), Vector2(3, 5)], [PARTY, Vector2(10, 5.5), Vector2(16, 6)], [PARTY, Vector2(-6, 5), Vector2(-16, 5.5)], [Vector2(-7, -8.5), Vector2(-14, -7.5), Vector2(-19.5, -9)],
			[Vector2(-7, 5), Vector2(-11, -2), Vector2(-14, -7.5)], [Vector2(7, -8.5), Vector2(13, -8.0), Vector2(19, -7.4)], [Vector2(13, 5.5), Vector2(14.5, -1), Vector2(13, -8)],
			[Vector2(-8, -9), Vector2(-9.8, -17), Vector2(-9.6, -26)], [Vector2(8, -9), Vector2(9.6, -18), Vector2(9.6, -26)]]
	paint("crazy", SAND - 0.05, 0.13, all, func(x, z):
		var p := Vector2(x, z)
		if p.distance_to(PARTY) < 7.4:
			return true
		if absf(x) < 8.2 and z > -14.6 and z < -4.6:
			return true
		for w: Array in ways:
			if seg(p, w) < 1.15:
				return true
		return false, {"color": "#fff2df", "edge": 0.25, "smooth": 1.0, "wear": 1})
	# the pool: a marble rim, turquoise tiles, water
	var c := POOL.get_center()
	k.g("marble", c.x, c.y, POOL.size.x + 1.4, POOL.size.y + 1.4, {"y": SAND, "thick": 0.26, "style": 0})
	k.other({"type": "block", "pos": [c.x, SAND + 0.15, c.y], "size": [POOL.size.x, 0.26, POOL.size.y], "color": "#35c9ee"})
	k.other({"type": "water", "pos": [c.x, SAND + 0.31, c.y], "size": [POOL.size.x, 0.06, POOL.size.y]})
	k.take(c.x, c.y, POOL.size.x + 1.8, POOL.size.y + 1.8, 0.0, "pool")
	# a boardwalk down to the bay (the jetty would go on from here)
	for i in 4:
		k.m("dungeon/floor_wood_large", 0.6 - 0.55 * i, 13.9 + i * 2.95, -10.5, {"loose": true, "y": 0.02})
	k.take(-0.2, 18.0, 3.4, 12.0, -10.5, "boardwalk")


func buildings() -> void:
	k.b("cloud_villa", 0, -21.4, 0, {"look": 0})
	k.b("cottage", -15.6, -20.4, 32, {"look": 2})
	k.b("cottage", 16.4, -19.6, -35, {"look": 1})
	k.b("lighthouse", -25.4, -10.6, 67, {"look": 1})
	k.b("halo_cafe", 21.6, 6.6, -90, {"look": 1})
	k.b("shop", -21.4, 5.4, 90, {"look": 2, "sign": "The Last Resort"})
	k.b("outhouse", 11.0, -12.6, 180, {"look": 2})
	k.b("outhouse", 13.4, -12.2, 172, {"look": 1})
	k.b("slide", -7.7, -8.9, 90, {"look": 1, "loose": true})
	k.take(-8.2, -8.9, 3.4, 1.8, 0.0, "slide")
	k.b("swingset", -9.6, 13.2, 20, {"look": 1})
	k.b("sand_pile", -11.0, 19.6, 30, {"look": 1})
	k.b("sandbox", -14.2, 12.6, 15, {"look": 0})
	k.m("medieval/tent", 13.6, 18.4, 200)
	k.m("medieval/tent", 18.6, 15.8, 220)
	for e: Array in [[12.4, 6.9, 90], [11.6, 10.6, 20], [24.8, 16.2, 40]]:
		k.b("picnic_table", e[0], e[1], e[2], {"look": 1})
	k.b("hoop_pole", -22.4, 19.4, 130, {"look": 0})
	k.b("merry_go_round", 14.2, 24.8, 0, {"look": 0})
	k.b("sign_deadend", 2.6, 20.6, 10, {"look": 0})
	k.b("sign_demons", 18.2, -4.0, -60, {"look": 0})
	k.b("sign_noparking", -6.4, 21.6, -10, {"look": 0})


func party() -> void:
	var y := 0.08
	k.b("dance_floor", PARTY.x, PARTY.y, 0, {"look": 0, "y": y})
	k.b("disco_ball_stand", PARTY.x - 4.3, PARTY.y - 3.4, 0, {"look": 2, "y": y})
	k.b("disco_ball_stand", PARTY.x + 4.3, PARTY.y - 3.4, 0, {"look": 2, "y": y})
	for e: Array in [["band_synth", -0.6, -4.5, 0], ["band_bassdrum", 1.3, -4.6, 0], ["band_snare", 2.4, -4.1, 0], ["band_guitar", -2.1, -4.4, 0], ["band_trumpet", -3.0, -4.6, 40],
			["party_disco_ball", 3.5, -4.5, 0], ["fire_extinguisher", -4.7, 1.2, 0], ["fire_extinguisher", 4.9, 2.8, 0], ["rocket_palm", 5.4, -1.6, 0], ["rocket_big", -5.4, -1.4, 0]]:
		k.prop(e[0], PARTY.x + e[1], PARTY.y + e[2], e[3], y)
	# foam, heaped along two sides and over a corner of the floor
	for e: Array in [[-3.9, 3.0, 5.2, 3.2, 0.6, 35], [3.6, 4.3, 6.0, 2.8, 0.55, -12], [-4.8, -0.8, 3.6, 2.0, 0.5, 95], [-0.4, 4.9, 4.2, 2.4, 0.55, 5], [1.7, 1.7, 3.0, 2.2, 0.35, 60], [4.9, 0.9, 2.8, 1.7, 0.45, 80]]:
		k.g("foam_suds", PARTY.x + e[0], PARTY.y + e[1], e[2], e[3], {"y": SAND + y + (0.1 if absf(e[0]) < 2.0 and e[1] < 3.0 else 0.0), "thick": e[4], "yaw": e[5]})
	k.fx("bubbles", PARTY.x - 3, SAND + 0.3, PARTY.y + 3, {"scale": 2.0, "amount": 2.0})
	k.fx("bubbles", PARTY.x + 3, SAND + 0.3, PARTY.y + 3.4, {"scale": 2.0, "amount": 2.0})
	k.fx("notes", PARTY.x, SAND + 1.0, PARTY.y - 4.5)


func tub() -> void:
	var box := Rect2(TUB - Vector2(8, 8), Vector2(16, 16))
	paint("hell_cinders", SAND - 0.05, 0.11, box, func(x, z): return Vector2(x, z).distance_to(TUB) < 6.0 and out(x, z) < -0.8, {"edge": 1.0, "smooth": 1.0})
	paint("lava_pool", SAND, 0.42, box, func(x, z): return Vector2(x, z).distance_to(TUB) < 3.0, {"smooth": 1.0})
	for i in 7:
		var a := deg_to_rad(180.0 + 45.0 * (i + 1))
		var p := TUB + Vector2.from_angle(a) * 3.7
		k.b("slab_mound_small", p.x, p.y, 90.0 - rad_to_deg(a), {"look": 0, "loose": true, "size": [1.05, 0.95, 0.85]})
	k.take(TUB.x, TUB.y, 8.6, 8.6, 0.0, "hot tub")
	k.b("stone_pillar_leaning", TUB.x + 4.0, TUB.y - 5.2, 200, {"look": 0, "scale": 0.62, "loose": true})
	k.b("flame_grass", TUB.x - 3.6, TUB.y + 4.6, 20, {"look": 0, "loose": true})
	k.b("flame_grass", TUB.x - 4.6, TUB.y - 4.0, 70, {"look": 0, "loose": true})
	k.b("hell_brazier", TUB.x - 4.7, TUB.y + 2.3, 90, {"loose": true})
	k.b("hell_brazier", TUB.x - 4.7, TUB.y - 2.3, 90, {"loose": true})
	k.fx("steam", TUB.x, SAND + 0.5, TUB.y, {"scale": 2.5, "amount": 1.5})
	k.fx("embers", TUB.x, SAND + 0.4, TUB.y, {"scale": 1.5})
	k.light(TUB.x, SAND + 1.2, TUB.y, "#ff7a2a", 7.0, 2.0)
	k.prop("snowman", TUB.x - 5.9, TUB.y - 3.6, 75)      # (he was told it was a spa)


func green() -> void:
	# palms: [x, z, size]. Their coconuts hang loose in a game
	for e: Array in [[-9.0, -13.4, 1.05], [9.6, -14.6, 0.0], [-10.4, -3.6, 0.95], [9.2, -3.4, 0.9], [15.2, 1.0, 1.1], [15.6, 12.6, 1.0], [25.0, 13.6, 1.15], [9.6, 13.8, 0.9], [8.0, 22.6, 1.1], [-5.4, 17.2, 0.85],
			[-17.2, 14.0, 1.0], [-22.0, 13.6, 1.15], [-28.2, 2.4, 1.0], [-17.4, -13.4, 1.1], [-24.6, -19.0, 1.0], [-7.6, -28.8, 1.05], [22.6, -17.6, 1.1], [18.8, -1.4, 0.8], [28.6, 0.6, 1.0], [20.4, 21.6, 1.05]]:
		if e[2] > 0.0:
			k.take(e[0], e[1], 1.2, 1.2, 0.0, "palm")
			k.b("palm", e[0], e[1], k.rng.randi() % 360, {"scale": e[2], "loose": true})
	for i in 46:
		var a: float = k.rng.randf() * TAU
		var r: float = k.rng.randf_range(12.0, 28.5)
		var p := Vector2.from_angle(a) * r
		if k.room_at(p.x, p.y) > 0.8 and out(p.x, p.y) < -3.5 and (p.distance_to(Vector2(0, -21)) < 14.0 or p.distance_to(Vector2(-23, -9)) < 7.5 or p.distance_to(Vector2(22, 9)) < 8.5 or p.distance_to(Vector2(-22, 6)) < 8.0):
			k.b(["bush_flowering", "bush", "fern", "flowers_wild", "bush_flowering", "flowers_tulips"][i % 6], p.x, p.y, i * 50, {"pad": 0.1})
	for e: Array in [["A", 30.0, 12.0], ["C", 32.2, -13.5], ["B", -33.4, -3.6], ["E", -31.0, -17.5], ["D", -26.6, 20.4], ["A", -13.0, 27.0], ["C", 22.6, 25.2], ["B", 10.6, 28.6], ["E", 3.2, -33.8]]:
		k.m("medieval/rock_single_" + e[0], e[1], e[2], k.rng.randi() % 360, {"loose": true, "y": -0.08})


func things() -> void:
	# sandcastles, with what built them
	for e: Array in [[-7.6, 19.6, 1.6], [-13.8, 17.0, 1.4], [5.6, 17.4, 1.6], [9.8, 18.8, 1.2], [23.2, 18.0, 1.5], [-20.6, 17.2, 1.2], [-3.8, 14.2, 1.0]]:
		k.prop("sandbox_sandcastle", e[0], e[1], -1.0, 0.0, {"scale": e[2]})
		k.around([["sandbox_pail", "sandbox_shovel"], ["sandbox_pail", "sandbox_rake"], ["sandbox_pail", "sandbox_funnel"]][int(e[0] + 40) % 3], e[0], e[1], 0.9, 2.0, 0.2)
	k.around(["sandbox_dump_truck", "sandbox_excavator", "sandbox_sifter", "sport_beachball"], -13.0, 14.6, 1.6, 4.0)
	for e: Array in [[-4.0, 20.4], [7.4, 16.4], [12.0, 14.0], [22.0, 13.0], [-18.2, 17.4], [6.2, -4.0], [-2.4, 12.6], [28.4, 7.6], [-26.0, 14.0], [16.0, -13.4]]:
		k.prop("sport_beachball", e[0], e[1])
	for e: Array in [["med_stall", 6.6, 20.6, 200], ["med_stall", 10.8, 21.8, 170], ["dungeon/chest_gold", 19.8, 24.4, 200], ["restaurant/crate_tomatoes", 8.6, 20.4, 20], ["restaurant/crate", 8.8, 22.0, 70], ["rocking_chair", 16.6, 22.6, 170], ["rocking_chair", 18.0, 22.2, 190],
			["pteranodon_father_sky", 24.4, 20.4, 210], ["sport_beachball", 17.4, 25.0, 0], ["dungeon/barrel_small", 20.6, 18.6, 0], ["city/bench", 1.8, 24.6, 180], ["bench", -10.4, 22.8, 10], ["trash_can", 4.6, 13.6, 0]]:
		k.prop(e[0], e[1], e[2], e[3])
	# by the pool
	for e: Array in [["rocking_chair", -3.4, -5.4, 180], ["rocking_chair", -1.4, -5.3, 170], ["dungeon/table_small", -2.4, -5.0, 0], ["furniture/couch", 3.6, -5.2, 180], ["furniture/table_low", 6.9, -8.8, 90],
			["sarge_penguin", 6.9, -11.4, 270], ["flower_pot_geraniums", -6.6, -13.6, 0], ["flower_pot_geraniums", 6.6, -13.6, 0], ["dungeon/trunk_large_A", 2.8, -13.6, 0], ["dungeon/trunk_medium_C", 4.3, -13.5, 20], ["dungeon/trunk_small_B", 1.6, -13.6, 80]]:
		k.prop(e[0], e[1], e[2], e[3])
	# the bar: stools and barrels out front, stores behind
	for e: Array in [["dungeon/barrel_large", 14.6, 3.4, 0], ["dungeon/stool", 13.4, 3.0, 0], ["dungeon/stool", 14.4, 2.0, 0], ["dungeon/barrel_large", 14.4, 9.8, 0], ["dungeon/stool", 13.2, 9.4, 0], ["dungeon/stool", 14.6, 11.2, 0],
			["restaurant/menu", 15.4, 4.2, 270], ["dungeon/keg", 28.0, 4.6, 90], ["crate", 28.2, 6.2, 10], ["med_casks", 27.6, 10.0, 90], ["trash_can", 26.4, 1.2, 0], ["crate", 24.2, 12.6, 30], ["dungeon/box_large", 23.0, 0.9, 0]]:
		k.prop(e[0], e[1], e[2], e[3])
	# the gift shop's front
	for e: Array in [["sport_bicycle", -15.4, 1.4, 90], ["sport_tricycle", -15.0, 9.6, 60], ["med_stall", -14.6, 7.6, 90], ["plush_raccoon", -15.6, 3.2, 90], ["pteranodon_jessique", -19.6, 12.4, 120], ["city/box_A", -27.4, 6.0, 0], ["city/box_B", -27.2, 7.3, 0],
			["barrel", -16.4, -1.2, 0], ["wheelie_bin", -24.0, -1.4, 0]]:
		k.prop(e[0], e[1], e[2], e[3])
	# the lighthouse, the bungalows, the tents, the back lawn
	k.around(["dungeon/chest", "barrel", "med_rope", "crate", "bench"], -21.0, -13.6, 1.0, 7.0)
	k.around(["pokey_cactus", "bench", "rocking_chair", "flower_bucket_tulips"], -12.0, -21.0, 1.0, 6.5)
	k.around(["rocking_chair", "flower_pot_geraniums", "crate", "med_bucket"], 18.0, -15.0, 1.0, 5.5)
	k.around(["dungeon/barrel_small", "dungeon/trunk_medium_B", "bench", "crate"], 0.0, -29.6, 1.0, 6.5)
	k.around(["med_bucket", "dungeon/chest_gold", "sandbox_pail", "plush_raccoon"], 16.2, 18.8, 1.5, 4.5)
	k.around(["city/bench", "trash_can", "barrel", "honey_pot"], 6.0, -1.0, 2.0, 5.5)
	k.around(["bench", "med_jar", "crate"], -10.0, 0.0, 1.0, 5.0)
	k.around(["rocket_heart", "rocket_ring", "crate"], 7.4, 24.6, 0.5, 3.0)
