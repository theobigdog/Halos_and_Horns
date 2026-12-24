# Cloud Nine (new map, rough layout, Dec 23 2026): a round garden island in the morning sky. The Tree of Life in a ring of marble,
# three terraces rising behind it to the winged tower, the Pearly Gates where the angels come in, a cloister, a cafe, two cloud houses.
#   godot --headless --path . -s res://tools/new_maps/cloud_nine.gd
# A place is a bearing from the tree (0 = north, 90 = east) and metres out. Every number is a first guess.
extends SceneTree

const HALF := 36.0
const R := 34.6                 # the round edge
const LV := 1.5                 # one terrace's rise: five steps
# terraces: [how far out the front is, half its width in degrees]
const TERR := [[12.0, 45.0], [16.8, 33.0], [21.5, 20.0]]
var k


func pol(deg: float, r: float) -> Vector2:
	return Vector2(sin(deg_to_rad(deg)), -cos(deg_to_rad(deg))) * r


func level(x: float, z: float) -> int:
	var r := Vector2(x, z).length()
	var a := absf(rad_to_deg(atan2(x, -z)))
	var n := 0
	for t: Array in TERR:
		if r > t[0] and a < t[1]:
			n += 1
	return n


func floor_y(x: float, z: float) -> float:
	return level(x, z) * LV


# Ground cut to a shape: every square whose middle `is_in` says yes to. The box is what it is cut from.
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


# A run that curves round the tree at r metres, `span` degrees of it, its good side to the middle.
func arc(kind: String, deg: float, r: float, span: float, high: float, thick: float, y := 0.0, more := {}) -> void:
	var p := pol(deg, r)
	var d := {"y": y, "thick": high, "yaw": -deg, "bend": span}
	d.merge(more, true)
	k.g(kind, p.x, p.y, deg_to_rad(span) * r, thick, d)


# Marble steps down from a terrace's edge at p, going down toward `to`.
func steps(p: Vector2, to: Vector2, wide: float, y0: float) -> void:
	to = to.normalized()
	var yaw := rad_to_deg(atan2(to.x, to.y))
	for i in 4:
		var a := -0.8
		var b := 0.42 * (i + 1) + 0.12
		var c := p + to * (a + b) * 0.5
		k.g("marble", c.x, c.y, wide + 0.5 * i, b - a, {"y": y0, "thick": LV - 0.3 * (i + 1), "yaw": yaw, "style": 0})
	var m := p + to * 1.1
	k.take(m.x, m.y, wide + 1.2, 4.6, yaw, "steps")


# The white face of a terrace, with a coping you can see: along its front (short lengths, turned) and down both its sides.
func face(t: Array, y: float) -> void:
	var r: float = t[0]
	var w: float = t[1]
	var n := int(ceil(w * 2.0 / 7.5))
	for i in n:
		var d := -w + w * 2.0 * (i + 0.5) / n
		wall(pol(d, r), -d, deg_to_rad(w * 2.0 / n) * (r + 0.35) + 0.06, y, 0.02 if i % 2 else 0.025)
	for s: float in [-1.0, 1.0]:
		wall(pol(w * s, (r + R + 0.6) * 0.5), 90.0 - w * s, R + 0.9 - r, y, 0.015)


func wall(p: Vector2, yaw: float, long: float, y: float, lip: float) -> void:
	for e: Array in [[LV + lip, 0.7, "#fbf7ee"], [LV - 0.16, 0.8, "#d9b45c"], [LV - 0.24, 0.84, "#f3eee4"], [0.22, 0.95, "#fbf7ee"]]:   # (coping, a gilt line under it, the face, a foot)
		k.other({"type": "block", "pos": [snappedf(p.x, 0.001), snappedf(y + e[0] * 0.5, 0.001), snappedf(p.y, 0.001)], "rot": [0, snappedf(yaw, 0.1), 0], "size": [snappedf(long, 0.01), snappedf(e[0], 0.001), e[1]], "color": e[2]})


func bp(kind: String, deg: float, r: float, more := {}, turn := 0.0) -> void:
	var p := pol(deg, r)
	k.b(kind, p.x, p.y, -deg + turn, more)


func pp(id: String, deg: float, r: float, turn := 0.0, y := 0.0) -> void:
	var p := pol(deg, r)
	k.prop(id, p.x, p.y, fposmod(-deg + turn, 360.0), y)


func _initialize() -> void:
	var line := []
	for i in 96:
		line.append(R / HALF)
	k = load("res://tools/new_maps/kit.gd").new("Cloud Nine", HALF, 9, {"time": "day", "weather": "sunny_cloudy", "backdrop": "island", "sky": "gold_morning",
			"ground_color": "#ffffff", "wall_color": "#f4f1ea", "outline": line})
	k.floors = floor_y
	grounds()
	buildings()
	edge()
	garden()
	things()
	k.starts(Vector2(0, 30.8), pol(56, 28.5))
	k.save("cloud_nine")
	quit()


func grounds() -> void:
	var all := Rect2(-HALF, -HALF, HALF * 2, HALF * 2)
	# lawn all over, but where the marble goes
	paint("grass", -0.06, 0.12, all, func(x, z): return Vector2(x, z).length() < R + 0.9, {"color": "#fbffdc", "grow": 2, "smooth": 1.0})
	var way := func(x: float, z: float, more: float) -> bool:
		var r := Vector2(x, z).length()
		var a := rad_to_deg(atan2(x, -z))
		if r > 5.6 - more and r < 9.3 + more:                                       # the ring round the tree
			return true
		if absf(x) < 2.6 + more and z > 7.0 and z < R - 1.0:                        # up from the gates
			return true
		if Vector2(x, z - 14.4).length() < 4.0 + more:                              # round the fountain
			return true
		if absf(x) < 2.6 + more and z < -7.0 and z > -12.6:                         # to the terraces
			return true
		if x > 7.0 and x < 15.6 and absf(z + 4.5) < 5.4 + more:                     # the cafe's terrace
			return true
		if r > 29.4 - more and r < 32.6 + more and absf(a) > 58.0 and absf(a) < 176.0 and not (a < -60.0 and a > -112.0):   # the walk along the brink
			return true
		for d: float in [101.0, -114.0, 62.0, -58.0]:                               # and the ways out to it
			var p := pol(d, 1.0)
			if absf(x * p.y - z * p.x) < 1.2 + more and x * p.x + z * p.y > 8.0 and r < 31.0:
				return true
		return false
	paint("marble", 0.0, 0.09, all, func(x, z): return way.call(x, z, 0.4), {"style": 1, "smooth": 0.8})
	paint("marble", 0.0, 0.12, all, func(x, z): return way.call(x, z, 0.0), {"style": 0, "smooth": 0.8})
	# the three terraces, a pale lawn let into each
	for i in 3:
		var t: Array = TERR[i]
		var y := LV * i
		var box := Rect2(-26, -HALF, 52, 28)
		paint("marble", y, LV, box, func(x, z):
			var r := Vector2(x, z).length()
			var a := deg_to_rad(float(t[1])) - absf(atan2(x, -z))
			return r > float(t[0]) + 0.1 and a > 0.0 and r * sin(a) > 0.1 and r < R + 0.9, {"style": i % 2})
		face(t, y)
		if i < 2:
			paint("grass", y + LV - 0.04, 0.09, box, func(x, z):
				var r := Vector2(x, z).length()
				var a := absf(rad_to_deg(atan2(x, -z)))
				return level(x, z) == i + 1 and r > float(t[0]) + 3.6 and r < R + 0.9 and a > float(TERR[i + 1][1]) + 2.5 and a < float(t[1]) - 2.0,
				{"color": "#fbffdc", "grow": 2, "smooth": 0.8})
	# steps: up the middle and up both sides of every terrace
	steps(pol(0, 12.05), Vector2(0, 1), 5.0, 0.0)
	for s: float in [-1.0, 1.0]:
		steps(pol(45 * s, 21.5), Vector2(s, 1), 4.0, 0.0)
		steps(pol(21 * s, 16.85), -pol(21 * s, 1), 3.4, LV)
		steps(pol(33 * s, 26.5), Vector2(s * cos(deg_to_rad(33)), sin(deg_to_rad(33))), 3.4, LV)
		steps(pol(20 * s, 27.5), Vector2(s * cos(deg_to_rad(20)), sin(deg_to_rad(20))), 3.0, LV * 2)
	steps(pol(0, 21.55), Vector2(0, 1), 4.0, LV * 2)


func buildings() -> void:
	k.b("tree_of_life", 0, 0, 20, {"look": 0})
	k.b("pearly_gates", 0, 23.0, 0, {"look": 0})
	k.b("cloister", -20.4, 1.0, 90, {"look": 0})
	k.b("halo_cafe", 20.5, -4.5, -90, {"look": 3})
	bp("cloud_villa", 128, 24, {"look": 0})
	bp("cloud_cottage", -139.8, 25.4, {"look": 1})
	bp("cloud_tower", 0, 28.3, {"look": 0})
	bp("waterfall", -53, 29.4, {"look": 2})
	k.b("fountain_medium_holy", 0, 14.4, 0, {"look": 1})


func edge() -> void:
	# pearl and gold railing all round, just past the wall, and clouds piled up behind it over the island's corners
	for i in 12:
		arc("border_pearly", i * 30.0 + 15.0, R + 1.0, 30.0, 1.7, 0.6)
	for d: float in [45.0, 135.0, 225.0, 315.0]:
		arc("border_clouds", d, 38.9, 50.0, 1.9, 5.0, -0.2)
		arc("border_clouds", d, 42.8, 38.0, 3.0, 5.5, -0.3)
		arc("border_clouds", d, 47.2, 20.0, 4.0, 6.0, -0.3)
		arc("border_clouds", d + 45.0, 38.2, 42.0, 1.0, 3.2, -0.2)
	# clouds along the terraces' feet, so they seem to rise out of them
	for s: float in [-1.0, 1.0]:
		arc("border_clouds", 29.5 * s, 11.3, 27.0, 1.0, 1.3)
		arc("border_clouds", 6.0 * s, 16.0, 11.0, 0.9, 1.0, LV)
		arc("border_clouds", 28.5 * s, 16.0, 8.0, 0.9, 1.0, LV)
		arc("border_clouds", 13.0 * s, 20.8, 12.0, 0.9, 1.0, LV * 2)
		# and a gilded rail along their brows, open at the steps
		arc("border_pearly", 27.0 * s, 12.3, 33.0, 0.8, 0.3, LV + 0.03)
		arc("border_pearly", 6.0 * s, 17.1, 14.0, 0.8, 0.3, LV * 2 + 0.03)
		arc("border_pearly", 13.2 * s, 21.8, 12.0, 0.8, 0.3, LV * 3 + 0.03)
	# clouds to walk through, low, at the brink
	for e: Array in [[-70.0, 31.5, 8.0], [81.0, 32.0, 9.0], [152.0, 31.5, 8.0], [-160.0, 31.5, 8.0], [39.0, 31.5, 7.0], [-39.0, 31.5, 7.0]]:
		var p := pol(e[0], e[1])
		k.g("cloud_white", p.x, p.y, e[2], 3.0, {"y": floor_y(p.x, p.y), "thick": 1.3, "yaw": -float(e[0])})


func garden() -> void:
	# lamps round the ring and up the terraces
	for d: float in [38.0, 125.0, 160.0, 200.0, 235.0, 322.0]:
		bp("holy_street_lamp", d, 10.1)
	for e: Array in [[-14.0, 19.8], [14.0, 19.8], [-40.0, 14.0], [40.0, 14.0]]:
		bp("holy_street_lamp", e[0], e[1])
	for z: float in [18.6, 27.0]:
		for s: float in [-1.0, 1.0]:
			k.b("holy_path_light", 3.4 * s, z, 0, {"loose": true})
	# blossom trees and beds in the lawns
	for e: Array in [[143, 15.2, 1.0], [-140, 14.6, 1.0], [-160, 14.6, 0.9], [112, 15.3, 0.9], [155, 21.5, 1.0], [96, 27.7, 1.0], [-115, 27.2, 1.0], [66, 27.5, 1.0],
			[-41, 31.0, 1.1], [41, 31.0, 1.1], [-28, 32.0, 1.0], [28, 32.0, 1.0]]:
		bp("divine_cloud_blossom", e[0], e[1], {"scale": e[2], "pad": 0.1}, 30.0 * (int(e[1] * 10) % 7))
	# hedges in blossom to go round, rose arches over the ways out, round beds, two little shrines
	for e: Array in [[152.0, 25.6, 24.0], [-161.0, 27.0, 14.0], [79.0, 27.6, 14.0], [121.0, 13.4, 22.0], [-146.0, 16.6, 20.0]]:
		arc("hedge_tall_blossom", e[0], e[1], e[2], 1.7, 0.7)
		for i in 7:
			var q := pol(e[0] + e[2] * (i / 6.0 - 0.5), e[1])
			k.take(q.x, q.y, 1.3, 1.3, 0.0, "hedge")
	bp("flowers_rose_arch", 101, 14.2, {"loose": true, "scale": 1.15})
	bp("flowers_rose_arch", -114, 14.4, {"loose": true, "scale": 1.15})
	for e: Array in [[147, 12.4], [-152, 13.0], [-120, 28.6]]:
		bp("flowers_bed_round", e[0], e[1])
	bp("wayside_shrine", 162, 27.6, {"look": 0}, 180.0)
	bp("wayside_shrine", -119, 32.8, {"look": 1})
	var low := ["divine_lilies", "divine_halo_flowers", "divine_starbells", "flowers_roses_white", "divine_feather_fern", "flowers_lavender", "divine_gilded_bush", "flowers_daisies"]
	for e: Array in [[135, 12.2], [150, 12.0], [-130, 12.0], [-148, 12.2], [118, 13.0], [165, 17.0], [-168, 17.6], [-114, 17.4], [100, 26.0], [62, 22.5], [52, 21.0], [-54, 19.5], [-48, 24.5],
			[146, 29.6], [-120, 29.6], [-155, 28.5], [-38, 20.5], [38, 18.5], [-28, 22.0], [28, 22.5], [-26, 27.0], [26, 27.5]]:
		for i in 4:
			var c := pol(e[0], e[1]) + Vector2.from_angle(TAU * i / 4.0 + float(e[0])) * 1.1
			if k.room_at(c.x, c.y) > 0.6:
				k.b(low[(i + int(e[1])) % low.size()], c.x, c.y, i * 70, {"pad": 0.0})
	k.fx("feathers", 0, 0.2, 0, {"scale": 2.0})
	k.fx("holy_light", 0, LV * 3, -24)
	k.fx("petals", pol(-41, 27).x, 1.2, pol(-41, 27).y)


func things() -> void:
	# the cafe's tables outside
	for e: Array in [[12.6, -8.0], [12.4, -4.6], [12.6, -1.2]]:
		k.prop("restaurant/table_round_A_small", e[0], e[1])
		for i in 3:
			var a: float = TAU * i / 3.0 + float(e[1])
			k.prop(["restaurant/chair_A", "restaurant/chair_B", "restaurant/chair_A"][i], e[0] + cos(a) * 1.05, e[1] + sin(a) * 1.05, fposmod(270.0 - rad_to_deg(a), 360.0))
	k.prop("cake_tiered", 14.4, -9.0)
	k.prop("cupcake_giant", 14.5, 0.0)
	k.prop("flower_vase_roses", 14.6, -6.6)
	k.prop("restaurant/menu", 10.9, -9.2, 270)

	# the band on the west terrace
	pp("band_harpsichord", -27.0, 20.0, 10)
	pp("band_violin", -23.0, 19.4)
	pp("band_lute", -30.5, 18.7)
	pp("restaurant/chair_A", -30.5, 21.4, 20)
	pp("band_organ", -29.0, 24.5)
	pp("band_xylophone", -23.8, 24.6)
	pp("dungeon/stool", -26.0, 21.8)
	k.fx("notes", pol(-26, 20.5).x, LV * 2 + 0.4, pol(-26, 20.5).y)
	# the library on the east one
	for e: Array in [["bookcase_tall_holy", 23.6, 25.0], ["bookcase_tall_holy", 26.2, 25.0], ["bookshelf_low_holy", 28.8, 25.0], ["bookcase_tall_holy", 28.6, 29.2], ["bookshelf_low_holy", 24.0, 29.2]]:
		pp(e[0], e[1], e[2])
	pp("med_lectern", 26.0, 22.0)
	pp("books", 23.0, 21.5)
	pp("furniture/book_set", 29.8, 21.4)
	pp("books", 27.5, 23.3)
	pp("restaurant/chair_B", 24.3, 19.6, 180)
	# the lower terrace
	for s: float in [-1.0, 1.0]:
		pp("bench", 14.0 * s, 14.2)
		pp("city/bench", 39.5 * s, 16.2, 0)
		pp("flower_vase_roses", 24.0 * s, 13.6)
		pp("flower_pot_geraniums", 30.0 * s, 15.2)
		pp("dungeon/candle_triple", 5.0 * s, 23.0)
		pp("dungeon/chest_gold", 12.0 * s, 32.0)
	pp("beehive", 42.0, 27.5)
	pp("honey_pot", 38.0, 26.0)
	pp("flower_bucket_tulips", -37.0, 24.0)
	# round the ring
	for d: float in [50.0, 142.0, 218.0, 310.0]:
		pp("bench", d, 10.0)
		pp("flower_vase_roses" if int(d) % 4 else "flower_pot_geraniums", d + 9.0, 10.1)
	pp("city/bench", 110.0, 10.3)
	pp("books", 131.5, 10.2)
	# in the cloister: under the arcades and out on the lawn
	for e: Array in [["med_lectern", -23.0, -5.3, 90], ["books", -20.0, -5.6, -1], ["dungeon/candle_triple", -26.0, -5.4, -1], ["med_throne", -28.0, 1.0, 90], ["bookshelf_low_holy", -29.6, 4.6, 90],
			["dungeon/chair", -22.0, 7.2, 180], ["dungeon/table_small", -20.6, 7.2, 0], ["med_jar", -12.0, 6.6, -1], ["dungeon/trunk_medium_B", -12.2, -4.6, 90], ["flower_pot_geraniums", -21.5, 3.4, -1],
			["med_candles", -29.4, -2.6, -1], ["dungeon/barrel_small", -25.2, 7.2, -1]]:
		k.prop(e[0], e[1], e[2], e[3])
	# at the gates, and in the lawns beyond
	for e: Array in [["dungeon/trunk_large_B", 5.0, 29.6], ["dungeon/trunk_medium_A", 6.4, 28.8], ["dungeon/trunk_small_C", 4.4, 28.4], ["city/bench", -5.6, 29.4], ["flower_bucket_tulips", -7.6, 28.4], ["bench", 7.6, 18.2],
			["flower_bucket_tulips", -4.6, 16.6], ["flower_pot_geraniums", 4.7, 15.8], ["bench", 5.2, 12.6], ["bench", -5.2, 12.8], ["sport_bicycle", 9.4, 25.6], ["dungeon/candle_triple", -8.2, 14.0]]:
		k.prop(e[0], e[1], e[2])
	k.around(["bench", "flower_vase_roses", "honey_pot", "dungeon/trunk_medium_C"], pol(98, 28).x, pol(98, 28).y, 0.5, 5.0)
	k.around(["furniture/book_set", "flower_pot_geraniums", "city/bench", "band_guitar"], pol(158, 26).x, pol(158, 26).y, 0.5, 5.0)
	k.around(["med_jar", "bench", "flower_bucket_tulips"], pol(-112, 29).x, pol(-112, 29).y, 0.5, 5.0)
	k.around(["bench", "med_apples", "flower_vase_roses", "beehive"], pol(66, 25).x, pol(66, 25).y, 0.5, 5.0)
	k.around(["med_bucket", "flower_pot_geraniums"], pol(-57, 22).x, pol(-57, 22).y, 0.5, 3.0)
	k.around(["dungeon/barrel_small", "flower_bucket_tulips", "bench", "med_wheel"], 11.0, 26.0, 0.5, 4.5)
	k.around(["plush_raccoon", "furniture/pillow_A", "flower_pot_geraniums", "bread_basket"], -10.5, 14.0, 0.5, 3.6)
	k.around(["restaurant/table_round_A_small", "restaurant/chair_B", "cake_layer", "flower_vase_roses"], 11.5, 13.5, 0.5, 4.0)
