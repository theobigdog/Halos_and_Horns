# Cloud Nine (Dec 23 2026): a round garden island in the morning sky. The Tree of Life in a ring of marble, three marble terraces rising
# behind it to the golden-domed rotunda and the winged tower, water falling down the middle of them into a pool; the Pearly Gates where the
# angels come in, a cloister, a cafe, two cloud houses, a waterfall at the brink.
#   godot --headless --path . -s res://tools/new_maps/cloud_nine.gd            (to tools/previews; -- --ship writes the game's map)
# A place is a bearing from the tree (0 = north, 90 = east) and metres out. Every number is a first guess.
extends SceneTree

const HALF := 36.0
const R := 35.4                 # the round edge
const LV := 1.5                 # one terrace's rise
# terraces: [how far out the front is, half its width in degrees, how far north its straight middle stands (the cascade's back)]
const TERR := [[13.0, 52.0, 12.5], [17.6, 40.0, 17.0], [22.2, 28.0, 22.0]]
const MID := 4.0                # half the straight middle of every front
var k


func pol(deg: float, r: float) -> Vector2:
	return Vector2(sin(deg_to_rad(deg)), -cos(deg_to_rad(deg))) * r


# How many terraces stand under a spot.
func level(x: float, z: float) -> int:
	var r := Vector2(x, z).length()
	var a := absf(rad_to_deg(atan2(x, -z)))
	var n := 0
	for t: Array in TERR:
		if (-z > t[2]) if absf(x) < MID else (r > t[0] and a < t[1]):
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


# A piece at a height of its own, whatever floor is under it.
func put(kind: String, p: Vector2, yaw: float, y: float, more := {}) -> void:
	var d := {"y": y - k.floor_at(p.x, p.y), "loose": true}
	d.merge(more, true)
	k.b(kind, p.x, p.y, yaw, d)


func bp(kind: String, deg: float, r: float, more := {}, turn := 0.0) -> void:
	var p := pol(deg, r)
	k.b(kind, p.x, p.y, -deg + turn, more)


func pp(id: String, deg: float, r: float, turn := 0.0, y := 0.0) -> void:
	var p := pol(deg, r)
	k.prop(id, p.x, p.y, fposmod(-deg + turn, 360.0), y)


# How far a spot is from the way between two others.
func off(x: float, z: float, a: Vector2, b: Vector2) -> float:
	return Vector2(x, z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, b))


func _initialize() -> void:
	var line := []
	for i in 96:
		line.append(R / HALF)
	k = load("res://tools/new_maps/kit.gd").new("Cloud Nine", HALF, 9, {"time": "day", "weather": "sunny_cloudy", "backdrop": "island", "sky": "gold_morning",
			"ground_color": "#ffffff", "wall_color": "#f4f1ea", "outline": line})
	k.floors = floor_y
	k.stand("cafe", "halo_cafe", 1, 20.5, -4.5, -90, self)
	k.stand("chapter room", "cloister", 1, -20.4, 1.0, 90, self)
	for i in 4:
		await physics_frame
	grounds()
	terraces()
	buildings()
	edge()
	garden()
	things()
	k.starts(Vector2(0, 30.8), pol(62, 28.4))
	k.finished = true
	k.save("cloud_nine")
	quit()


func grounds() -> void:
	var all := Rect2(-HALF, -HALF, HALF * 2, HALF * 2)
	# lawn all over, but where the marble goes
	paint("grass", -0.06, 0.12, all, func(x, z): return Vector2(x, z).length() < R + 0.6 and level(x, z) == 0, {"color": "#fbffdc", "grow": 2, "smooth": 1.0})
	var ways := []   # [from, to, half its width]
	for s: float in [-1.0, 1.0]:
		ways.append([pol(35.3 * s, 8.0), pol(35.3 * s, 11.6), 2.1])                  # the ring to the first terrace's steps
		ways.append([Vector2(18.2 * s, -10.6), pol(62 * s, 31.0), 1.5])               # its side steps to the brink
	ways.append([Vector2(12.0, -8.0), Vector2(18.2, -10.8), 1.5])
	ways.append([Vector2(-7.0, -6.0), Vector2(-18.2, -9.6), 1.3])
	ways.append([Vector2(-18.2, -9.6), Vector2(-32.4, -8.6), 1.0])
	for d: float in [101.0, -114.0]:                                               # out to the brink on both sides
		ways.append([pol(d, 8.0), pol(d, 31.0), 1.2])
	var way := func(x: float, z: float, more: float) -> bool:
		var r := Vector2(x, z).length()
		var a := rad_to_deg(atan2(x, -z))
		if level(x, z) > 0:
			return false
		if r > 5.6 - more and r < 9.3 + more:                                       # the ring round the tree
			return true
		if absf(x) < 2.6 + more and z > 7.0 and z < R - 1.0:                        # up from the gates
			return true
		if Vector2(x, z - 14.4).length() < 4.0 + more:                              # round the fountain
			return true
		if absf(x) < 5.4 + more and z < -7.0 and z > -13.0:                         # round the pool, to the cascade
			return true
		if x > 7.0 and x < 15.6 and absf(z + 4.5) < 5.4 + more:                     # the cafe's terrace
			return true
		if r > 29.4 - more and r < 32.6 + more and absf(a) > 60.0 and absf(a) < 176.0 and not (a < -60.0 and a > -112.0):   # the walk along the brink
			return true
		if r > 32.0 - more and r < 33.9 and a < -75.0 and a > -114.0:                # (narrower behind the cloister)
			return true
		return ways.any(func(w): return off(x, z, w[0], w[1]) < float(w[2]) + more)
	paint("marble", 0.0, 0.09, all, func(x, z): return way.call(x, z, 0.4), {"style": 1, "smooth": 0.8})
	paint("marble", 0.0, 0.12, all, func(x, z): return way.call(x, z, 0.0), {"style": 0, "smooth": 0.8})


# --- the terraces: marble bodies, a pale lawn let into each, and what faces them (marble_garden.gd): walls, steps, a pier over every joint
func terraces() -> void:
	for i in 3:
		var t: Array = TERR[i]
		var y := LV * i
		var box := Rect2(-30, -HALF, 60, 28)
		paint("marble", y, LV, box, func(x, z): return _on(i, x, z, 0.05), {"style": i % 2, "smooth": 0.5})
		if i < 2:
			paint("grass", y + LV - 0.04, 0.09, box, func(x, z):
				var r := Vector2(x, z).length()
				return level(x, z) == i + 1 and r > float(t[0]) + 5.0 and r < R + 0.5 and _side(x, z, float(t[1])) > 1.0 and _side(x, z, float(TERR[i + 1][1])) < -1.2,
				{"color": "#fbffdc", "grow": 2, "smooth": 0.8})
		# the cascade down the middle, a pier either side of it
		var fz: float = t[2]
		put("cascade_stair", Vector2(0, -(fz - 1.2)), 0, y)
		k.take(0, -(fz - 1.2), 8.8, 3.4, 0.0, "cascade")
		for s: float in [-1.0, 1.0]:
			_front(t, y, s, i)
	put("cascade_pool", Vector2(0, -(12.5 - 2.4 - 1.8)), 0, 0.08)
	k.take(0, -8.3, 7.8, 3.8, 0.0, "pool")
	for e: Array in [[12.5, 14.6, LV], [17.0, 19.6, LV * 2]]:
		put("cascade_rill", Vector2(0, -(e[0] + e[1]) * 0.5), 0, e[2], {"size": [1.0, 1.0, snappedf((e[1] - e[0]) / 2.3, 0.001)]})
		k.take(0, -(e[0] + e[1]) * 0.5, 2.6, e[1] - e[0], 0.0, "rill")


# Is a spot on terrace i, `inset` metres in from its faces?
func _on(i: int, x: float, z: float, inset: float) -> bool:
	var t: Array = TERR[i]
	var r := Vector2(x, z).length()
	if r > R + 0.6 or z > -8.0:
		return false
	if absf(x) < MID:
		return -z > float(t[2])
	return r > float(t[0]) + inset and _side(x, z, t[1]) > inset


# Metres inside a terrace's side (minus: past it).
func _side(x: float, z: float, wide: float) -> float:
	return Vector2(x, z).length() * sin(deg_to_rad(wide - absf(rad_to_deg(atan2(x, -z)))))


# What faces one half of a terrace: along its front from the cascade out to the corner, then along its side to the brink.
func _front(t: Array, y: float, s: float, i: int) -> void:
	var r: float = t[0]
	var w: float = t[1]
	var a0 := rad_to_deg(asin(4.16 / r))
	var wide := rad_to_deg(2.0 * asin(4.12 * 0.5 / r))
	if i == 0:
		var b := (a0 + w - wide) * 0.5
		run([pol(a0 * s, r), pol(b * s, r), pol((b + wide) * s, r), pol(w * s, r)], ["wall", "steps", "wall"], y, s, 1, true)
	else:
		run([pol(a0 * s, r), pol((w - wide) * s, r), pol(w * s, r)], ["wall", "steps"], y, s, 1, true)
	# down its side: [to how far out, what]
	var out: Array = [[[17.8, 1], [21.92, "steps"], [25.0, 0], [28.4, 2], [32.1, 0], [R + 0.4, 1]],
			[[20.9, 0], [24.0, 1], [28.12, "steps"], [32.0, 2], [R + 0.4, 0]],
			[[25.0, 1], [29.12, "steps"], [32.4, 0], [R + 0.4, 2]]][i]
	var at := pol(w * s, r)
	for e: Array in out:
		var to := pol(w * s, e[0])
		if e[1] is String:
			run([at, to], ["steps"], y, s, 0, false)
		else:
			run([at, to], ["wall"], y, s, e[1], i == 2)
		at = to
	pier(pol(w * s, r), -w * s, y, 1)


# Lengths from joint to joint. `look`: the wall's; `rail`: a balustrade along the walls' tops. A pier over every joint but the last.
func run(at: Array, what: Array, y: float, s: float, look: int, rail: bool) -> void:
	for i in what.size():
		var p: Vector2 = at[i]
		var q: Vector2 = at[i + 1]
		var long := p.distance_to(q)
		var c := (p + q) * 0.5
		# the good side looks down: to the middle along a front, away from the axis along a side
		var n := (q - p).normalized().orthogonal() * -s
		var yaw := rad_to_deg(atan2(n.x, n.y))
		pier(p, yaw, y, i % 2)
		if what[i] == "wall":
			put("garden_wall", c, yaw, y, {"look": look, "size": [snappedf(long / 3.0, 0.001), 1.0, 1.0]})
			k.take(c.x, c.y, long, 1.2, yaw, "terrace wall")
			if rail:
				put("gilt_balustrade", c, yaw, y + 1.52, {"size": [snappedf(long / 3.0, 0.001), 1.0, 1.0]})
		else:
			var f := c + n * 0.75
			put("garden_steps", f, yaw, y)
			k.take(f.x + n.x * 0.5, f.y + n.y * 0.5, 4.2, 3.4, yaw, "steps")
			# a threshold over the joint between the top step and the terrace
			var b := c - n * 0.55
			k.g("marble", b.x, b.y, 3.38, 1.1, {"y": y + LV - 0.1, "thick": 0.115, "yaw": yaw, "style": 1})
			k.take(b.x - n.x * 0.5, b.y - n.y * 0.5, 3.4, 2.4, yaw, "head of the steps")


func pier(p: Vector2, yaw: float, y: float, look: int) -> void:
	put("garden_pier", p, yaw, y, {"look": look})


func buildings() -> void:
	k.b("tree_of_life", 0, 0, 20, {"look": 0, "loose": true})
	k.take(0, 0, 6.0, 6.0, 0.0, "tree of life")
	k.b("pearly_gates", 0, 23.0, 0, {"look": 0})
	k.b("cloister", -20.4, 1.0, 90, {"look": 1})
	k.b("halo_cafe", 20.5, -4.5, -90, {"look": 1})
	bp("cloud_villa", 128, 24, {"look": 1})
	bp("cloud_cottage", -139.8, 25.4, {"look": 1})
	k.b("glory_rotunda", 0, -28.3, 0, {"look": 0, "pad": 0.1})
	k.b("glory_cupola", 9.6, -27.2, 0, {"look": 0, "loose": true})
	k.take(9.6, -27.2, 3.6, 3.6, 0.0, "cupola")
	k.b("cloud_tower", -10.2, -28.8, 20, {"look": 1, "scale": 0.75, "loose": true})
	k.take(-10.2, -28.8, 5.6, 5.6, 0.0, "tower")
	bp("waterfall", -63, 30.3, {"look": 2, "pad": 0.1})
	k.b("fountain_medium_holy", 0, 14.4, 0, {"look": 1})


func edge() -> void:
	# pearl and gold railing all round, just past the wall, at the height of the floor behind it
	for e: Array in [[0.0, 56.0, 3], [34.0, 12.0, 2], [-34.0, 12.0, 2], [46.0, 12.0, 1], [-46.0, 12.0, 1]]:
		arc("border_pearly", e[0], R + 0.55, e[1], 1.1, 0.4, e[2] * LV)
	for i in 8:
		arc("border_pearly", 52.0 + 32.0 * i + 16.0, R + 1.0, 32.0, 1.5, 0.5)
	# heaped clouds past it, with gaps to look out through, and the terraces rising out of them
	var dice := RandomNumberGenerator.new()
	dice.seed = 99
	var d := 58.0
	var i := 0
	while d < 302.0:
		var kind: String = ["cumulus_bank", "cumulus_puff", "cumulus_bank", "cumulus_tower", "cumulus_puff"][i % 5]
		var out: float = {"cumulus_bank": 3.9, "cumulus_puff": 2.6, "cumulus_tower": 6.4}[kind]
		_cloud(kind, d, R + out, dice, -0.5)
		d += {"cumulus_bank": 14.5, "cumulus_puff": 7.5, "cumulus_tower": 12.0}[kind]
		i += 1
	for e: Array in [[-50.0, 0.2], [-38.0, 1.2], [-25.0, 1.4], [-11.0, 1.2], [5.0, 1.5], [19.0, 1.2], [32.0, 1.4], [44.0, 0.2]]:
		_cloud("cumulus_tower" if int(e[0]) % 2 else "cumulus_bank", e[0], R + 3.9, dice, e[1])


func _cloud(kind: String, deg: float, r: float, dice: RandomNumberGenerator, y: float) -> void:
	var p := pol(deg, r)
	put(kind, p, -deg + dice.randf_range(-12.0, 12.0) + (180.0 if dice.randf() < 0.5 else 0.0), y, {"look": 0, "size": [snappedf(dice.randf_range(0.9, 1.15), 0.01), snappedf(dice.randf_range(0.85, 1.15), 0.01), 1.0]})


func garden() -> void:
	# lamps round the ring and up the terraces
	for d: float in [66.0, 125.0, 160.0, 200.0, 235.0]:
		bp("holy_street_lamp", d, 10.1)
	for s: float in [-1.0, 1.0]:
		k.b("holy_street_lamp", 5.0 * s, -19.4, 0, {"pad": 0.1})
		bp("holy_street_lamp", 46.0 * s, 17.6)
	for z: float in [18.6, 27.0]:
		for s: float in [-1.0, 1.0]:
			k.b("holy_path_light", 3.4 * s, z, 0, {"loose": true})
	# golden trees: two big ones framing the cascade, more on the terraces and round the lawns; white blossom between them
	for e: Array in [["oak", 24.0, 15.2, 0.95], ["oak", -24.0, 15.2, 0.95], ["maple", 46.0, 31.6, 0.9], ["maple", -46.0, 31.6, 0.9], ["park_round", 46.3, 21.6, 0.8], ["park_round", -46.3, 21.6, 0.8],
			["oak", 158.0, 20.6, 1.0], ["maple", -160.0, 21.8, 1.0], ["oak", 95.0, 28.6, 0.85], ["maple", 136.0, 14.6, 0.8], ["park_round", -140.0, 13.4, 0.9]]:
		_tree(e[0], e[1], e[2], e[3])
	for e: Array in [[150, 32.4, 0.9], [-158, 14.2, 1.0], [112, 14.8, 0.9], [168, 32.4, 0.9], [-121, 32.6, 0.9], [66, 29.0, 1.0], [34, 31.4, 1.0], [-34, 31.4, 1.0], [-170, 32.4, 0.9]]:
		bp("divine_cloud_blossom", e[0], e[1], {"scale": e[2], "pad": 0.1}, 30.0 * (int(e[1] * 10) % 7))
	# hedges in blossom to go round, rose arches over the ways out, round beds, two little shrines
	for e: Array in [[152.0, 26.4, 20.0], [-163.0, 27.4, 12.0], [80.0, 27.4, 11.0], [120.0, 13.2, 14.0]]:
		arc("hedge_tall_blossom", e[0], e[1], e[2], 1.7, 0.7)
		for i in 7:
			var q := pol(e[0] + e[2] * (i / 6.0 - 0.5), e[1])
			k.take(q.x, q.y, 1.3, 1.3, 0.0, "hedge")
	bp("flowers_rose_arch", 101, 14.2, {"loose": true, "scale": 1.15})
	bp("flowers_rose_arch", -114, 14.4, {"loose": true, "scale": 1.15})
	for e: Array in [[147, 12.0], [-150, 12.0], [-119, 28.8]]:
		bp("flowers_bed_round", e[0], e[1])
	bp("wayside_shrine", 163, 28.4, {"look": 0}, 180.0)
	# the cloister's long blank walls: roses up them, a bed at their foot
	for i in 5:
		var x := -28.6 + i * 3.6
		k.b("flowers_roses_climbing", x, 9.36, 0, {"loose": true, "size": [1.5, 1.35, 1.0]})
		k.b("divine_gilded_bush" if i % 2 else "flowers_roses_yellow", x + 1.7, 10.4, i * 50, {"pad": 0.0})
		k.b("flowers_daisies", x + 0.6, 9.95, i * 90, {"pad": 0.0})
	for i in 4:
		k.b("flowers_roses_climbing", -27.4 + i * 4.2, -7.36, 180, {"loose": true, "size": [1.5, 1.35, 1.0]})
	# flowers in drifts: yellow and white, a little blue
	var low := ["flowers_roses_yellow", "flowers_daisies", "divine_gilded_bush", "divine_halo_flowers", "flowers_roses_white", "divine_starbells", "divine_lilies", "flowers_daisies", "divine_feather_fern"]
	for e: Array in [[137, 11.6], [152, 13.6], [-131, 11.7], [-147, 14.6], [117, 15.6], [167, 16.6], [-168, 17.6], [-116, 11.6], [99, 26.0], [61, 23.5], [58, 18.0], [-59, 17.5], [-57, 21.5],
			[147, 29.0], [-150, 12.6], [-154, 28.6], [-36.5, 22.4], [36.5, 22.4], [-31, 28.4], [31, 28.4], [-49, 26.0], [49, 26.0], [26, 14.6], [-26, 14.6], [22, 31.5], [-7, 33.4], [172, 28.0]]:
		for i in 5:
			var c := pol(e[0], e[1]) + Vector2.from_angle(TAU * i / 5.0 + float(e[0])) * (0.75 + 0.35 * (i % 2))
			if k.room_at(c.x, c.y) > 0.8 and k.edge.within(c.x, c.y, 0.6):
				k.b(low[(i + int(e[1])) % low.size()], c.x, c.y, i * 70, {"pad": 0.0})
	k.fx("feathers", 0, 0.2, 0, {"scale": 2.0})
	k.fx("petals", pol(-41, 27).x, LV, pol(-41, 27).y)


func _tree(kind: String, deg: float, r: float, big: float) -> void:
	var p := pol(deg, r)
	# (only its trunk stands in the way: the crown reaches over whatever is near)
	put(kind, p, fposmod(deg * 3.0, 360.0), k.floor_at(p.x, p.y), {"look": 4, "scale": big})
	k.take(p.x, p.y, 1.7, 1.7, 0.0, "tree")


func things() -> void:
	# the cafe's tables outside, its cakes, and jars and cups inside
	for e: Array in [[12.6, -7.6], [12.4, -4.4], [12.6, -1.2]]:
		k.prop("restaurant/table_round_A_small", e[0], e[1])
		for i in 3:
			var a: float = TAU * i / 3.0 + float(e[1])
			k.prop(["restaurant/chair_A", "restaurant/chair_B", "restaurant/chair_A"][i], e[0] + cos(a) * 1.05, e[1] + sin(a) * 1.05, fposmod(270.0 - rad_to_deg(a), 360.0))
	k.prop("cake_tiered", 14.7, 1.0)
	k.prop("cupcake_giant", 10.4, 1.2)
	k.prop("flower_vase_roses", 14.7, -6.2)
	k.prop("restaurant/menu", 10.6, -9.2, 270)
	k.fill("cafe", 6, ["restaurant/jar_A_large", "cake_layer", "restaurant/jar_D_medium", "flower_vase_roses", "restaurant/menu", "restaurant/jar_C_medium"], self)

	# the band on the west terrace
	pp("band_harpsichord", -33.6, 24.6, 10)
	pp("band_violin", -36.6, 25.6)
	pp("band_lute", -31.4, 21.6)
	pp("restaurant/chair_A", -33.4, 26.2, 20)
	pp("band_organ", -34.6, 28.8)
	pp("band_xylophone", -31.6, 30.4)
	pp("dungeon/stool", -36.2, 28.0)
	pp("med_candles", -30.8, 33.2)
	k.fx("notes", pol(-33.6, 25.5).x, LV * 2 + 0.4, pol(-33.6, 25.5).y)
	# the library on the east one
	for e: Array in [["bookcase_tall_holy", 31.0, 25.0], ["bookcase_tall_holy", 33.4, 25.0], ["bookshelf_low_holy", 35.8, 25.0], ["bookcase_tall_holy", 36.0, 28.8], ["bookshelf_low_holy", 31.6, 29.6]]:
		pp(e[0], e[1], e[2])
	pp("med_lectern", 33.4, 22.4)
	pp("books", 30.6, 22.8)
	pp("furniture/book_set", 36.6, 26.6)
	pp("books", 33.6, 27.0)
	pp("restaurant/chair_B", 31.4, 20.4, 180)
	pp("furniture/lamp_standing", 36.4, 20.4)
	# the lower terrace: benches with a view, trunks, the beehive under the trees
	for s: float in [-1.0, 1.0]:
		pp("bench", 25.0 * s, 16.4)
		pp("city/bench", 48.6 * s, 18.8, 0)
		pp("flower_vase_roses", 20.6 * s, 15.6)
		pp("flower_pot_geraniums", 40.0 * s, 15.4)
		pp("dungeon/candle_triple", 13.4 * s, 20.6)
		pp("dungeon/chest_gold", 23.0 * s, 33.0)
	pp("beehive", 44.2, 28.6)
	pp("honey_pot", 48.8, 29.6)
	pp("med_apples", -44.2, 28.4)
	pp("flower_bucket_tulips", -48.8, 30.0)
	pp("furniture/pillow_A", -43.6, 24.4)
	pp("med_wheel", 43.6, 24.2)
	# round the rotunda
	pp("med_jar", 14.4, 32.6)
	pp("med_throne", -4.0, 33.6)
	pp("dungeon/trunk_medium_A", 25.8, 30.4)
	pp("flower_vase_roses", 14.8, 24.2)
	pp("med_candles", -15.0, 24.0)
	# round the ring
	for d: float in [82.0, 142.0, 218.0, 280.0]:
		pp("bench", d, 10.0)
		pp("flower_vase_roses" if int(d) % 4 else "flower_pot_geraniums", d + 9.0, 10.1)
	pp("city/bench", 110.0, 10.3)
	pp("books", 131.5, 10.2)
	# in the cloister: under the arcades, out on the lawn, and in the chapter room
	for e: Array in [["med_lectern", -23.0, -5.3, 90], ["books", -20.0, -5.6, -1], ["dungeon/candle_triple", -26.0, -5.4, -1], ["med_throne", -28.0, 1.0, 90], ["bookshelf_low_holy", -29.6, 4.6, 90],
			["dungeon/chair", -22.0, 7.2, 180], ["dungeon/table_small", -20.6, 7.2, 0], ["med_jar", -12.0, 6.6, -1], ["dungeon/trunk_medium_B", -12.2, -4.6, 90], ["flower_pot_geraniums", -21.5, 3.4, -1],
			["med_candles", -29.4, -2.6, -1], ["dungeon/barrel_small", -25.2, 7.2, -1]]:
		k.prop(e[0], e[1], e[2], e[3])
	k.fill("chapter room", 3, ["books", "furniture/book_set", "dungeon/candle_triple", "med_jar"], self, 0.3, 1.8)
	# at the gates, and in the lawns beyond
	for e: Array in [["dungeon/trunk_large_B", 5.0, 29.6], ["dungeon/trunk_medium_A", 6.4, 28.8], ["dungeon/trunk_small_C", 4.4, 28.4], ["city/bench", -5.6, 29.4], ["flower_bucket_tulips", -7.6, 28.4], ["bench", 7.6, 18.2],
			["flower_bucket_tulips", -4.6, 16.6], ["flower_pot_geraniums", 4.7, 15.8], ["bench", 5.2, 12.6], ["bench", -5.2, 12.8], ["sport_bicycle", 9.4, 25.6], ["dungeon/candle_triple", -8.2, 14.0]]:
		k.prop(e[0], e[1], e[2])
	k.around(["bench", "flower_vase_roses", "honey_pot", "dungeon/trunk_medium_C"], pol(99, 28).x, pol(99, 28).y, 0.5, 5.0)
	k.around(["furniture/book_set", "flower_pot_geraniums", "city/bench", "band_guitar"], pol(158, 25).x, pol(158, 25).y, 0.5, 5.0)
	k.around(["med_jar", "bench", "flower_bucket_tulips"], pol(-114, 30).x, pol(-114, 30).y, 0.5, 5.0)
	k.around(["bench", "med_apples", "flower_vase_roses", "beehive"], pol(66, 25).x, pol(66, 25).y, 0.5, 5.0)
	k.around(["med_bucket", "flower_pot_geraniums", "dungeon/barrel_small"], pol(-58, 20).x, pol(-58, 20).y, 0.5, 4.0)
	k.around(["dungeon/barrel_small", "flower_bucket_tulips", "bench", "med_wheel"], 11.0, 26.0, 0.5, 4.5)
	k.around(["plush_raccoon", "furniture/pillow_A", "flower_pot_geraniums", "bread_basket"], -9.5, 14.4, 0.5, 3.6)
	k.around(["restaurant/table_round_A_small", "restaurant/chair_B", "cake_layer", "flower_vase_roses"], 11.5, 13.5, 0.5, 4.0)
