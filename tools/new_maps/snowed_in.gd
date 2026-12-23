# Snowed In (Dec 23 2026): a mountain hamlet on a winter's eve, dusk, snow, 68 m across.
#   godot --headless --path . -s res://tools/new_maps/snowed_in.gd
# A frozen pond in the middle with the houses round it, all facing the ice: tavern north, barn north-east, sawmill east, cottages and small
# houses the rest. The decorated tree with its presents between tavern and pond, a fire with a ring of benches on the south shore (angels start behind it), a
# snowball fight west, snowy hedges making back yards with a way through each, a wall of dark firs round it all.
extends SceneTree

const HALF := 34.0
const WARM := "#ffb765"
const POND := Vector2(0.5, 1.0)
var k


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Snowed In", HALF, 2412, {"time": "dusk", "weather": "snow", "snowed": true, "backdrop": "mountains",
			"ground_color": "#dfe6ee", "wall_color": "#8a93a5"})
	k.starts(Vector2(0.5, 27.0), Vector2(3.5, -28.0))
	var c := [[-19.5, -17.0, 1], [-20.5, 17.5, 0]]
	k.stand("tavern", "tavern", 1, 1.5, -20.1, 0, self)
	k.stand("cottage west", "cottage", 1, c[0][0], c[0][1], _to_pond(c[0][0], c[0][1]), self)
	k.stand("cottage south", "cottage", 0, c[1][0], c[1][1], _to_pond(c[1][0], c[1][1]), self)
	k.stand("cabin", "log_lodge", 1, -24.6, 0.4, 90, self)
	k.stand("barn", "barn", 0, 20.0, -16.8, _to_pond(20.0, -16.8), self)
	for i in 4:
		await physics_frame
	_pond()
	_houses()
	_fire(0.5, 16.6)
	_edge()
	_hedges()
	_pines()
	_lamps()
	_snowmen()
	_small_things()
	_indoors()
	k.nudge("crate", Vector2(-10.7, 10.3), Vector2(-13.0, 10.3))
	k.finished = true
	k.save("snowed_in")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()


# ---------------------------------------------------------------- helpers

func _line(kind: String, x0: float, z0: float, x1: float, z1: float, high: float, thick: float, what := "") -> void:
	var a := Vector2(x0, z0)
	var b := Vector2(x1, z1)
	var yaw := rad_to_deg(atan2(-(b.y - a.y), b.x - a.x))
	var c := (a + b) * 0.5
	k.g(kind, c.x, c.y, a.distance_to(b), thick, {"thick": high, "yaw": yaw})
	if what != "":
		k.take(c.x, c.y, a.distance_to(b), thick, yaw, what)


# The yaw that turns a front (its +z) at (x, z) to look at the pond.
func _to_pond(x: float, z: float) -> float:
	return fposmod(rad_to_deg(atan2(POND.x - x, POND.y - z)), 360.0)


# Where a spot in a building's own metres is on the map.
func _on(x: float, z: float, yaw: float, at: Vector3) -> Vector3:
	return Vector3(x, 0, z) + Basis(Vector3.UP, deg_to_rad(yaw)) * at


# ---------------------------------------------------------------- the pieces

# The pond: how far its edge is from the middle, going round (a bay or two, never an oval).
func _edge_of(a: float) -> float:
	return _oval(a, Vector2(9.3, 6.5)) * (1.0 + 0.05 * sin(2.0 * a + 2.4) + 0.055 * sin(3.0 * a + 0.6) + 0.03 * sin(5.0 * a + 2.0))


func _oval(a: float, half: Vector2) -> float:
	return 1.0 / Vector2(cos(a) / half.x, sin(a) / half.y).length()


# How far the drifts round it reach: always past the rim of the ice, no wider than they have to be (footprints are drawn on the ground under them).
func _snow_to(a: float, half: Vector2) -> float:
	var drift := 2.4 + 0.9 * sin(2.0 * a + 0.9) + 0.65 * sin(3.0 * a + 4.0) + 0.4 * sin(7.0 * a + 1.3) + 0.25 * sin(11.0 * a)
	return maxf(_edge_of(a) + maxf(drift, 1.7), _oval(a, half) + 0.95)


# An oval of ice over a dark bed, and snow drifted up round it: deep in one place, thin in the next, so neither shore follows the other.
func _pond() -> void:
	var half := Vector2(10.8, 7.8)
	var strips := 22
	var deep := 2.0 * half.y / strips
	for i in strips:   # (the bed: opaque and flat, so its strips can't be told apart; each as long as the water is wide there, and a bit)
		var z0 := -half.y + i * deep
		var west := INF
		var east := -INF
		for q in 720:
			var at := Vector2.from_angle(TAU * q / 720.0) * _edge_of(TAU * q / 720.0)
			if at.y > z0 - 0.05 and at.y < z0 + deep + 0.05:
				west = minf(west, at.x - 0.35)
				east = maxf(east, at.x + 0.35)
		if east > west:
			k.other({"type": "block", "pos": [POND.x + (west + east) * 0.5, -0.01, POND.y + z0 + deep * 0.5], "size": [east - west, 0.05, deep], "color": "#2f6f9f"})
			for c: Vector2 in [Vector2(west, z0), Vector2(east, z0), Vector2(west, z0 + deep), Vector2(east, z0 + deep)]:
				if c.length() > _snow_to(c.angle(), half) - 0.7:
					print("the pond's bed shows past the snow at %.1v" % c)
	for q in 360:
		var a := TAU * q / 360.0
		if _edge_of(a) > _oval(a, half) - 0.25:
			print("no ice at the pond's edge at %d degrees" % q)
	k.other({"type": "ice", "pos": [POND.x, 0.05, POND.y], "size": [2.0 * half.x, 0.06, 2.0 * half.y], "oval": true})
	var cell := 0.5
	var nx := 58
	var nz := 46
	var rows := PackedStringArray()
	for j in nz:
		var s := ""
		for i in nx:
			var p := Vector2((i + 0.5 - nx * 0.5) * cell, (j + 0.5 - nz * 0.5) * cell)
			var a := p.angle()
			s += "1" if p.length() > _edge_of(a) and p.length() < _snow_to(a, half) else "0"
		rows.append(s)
	k.g("grass", POND.x, POND.y, nx * cell, nz * cell, {"y": 0.0, "thick": 0.15, "cells": "/".join(rows), "cell": cell, "smooth": 1.4, "edge": 0.6, "grow": 0})
	k.take(POND.x, POND.y, 17.5, 12.0, 0, "the pond")


func _houses() -> void:
	# walk-in: the tavern, two cottages, the barn
	k.b("tavern", 1.5, -20.1, 0, {"look": 1})
	k.light(2.0, 2.4, -14.2, WARM, 9.0, 2.0)
	k.light(1.5, 2.6, -18.5, "#ffb35c", 9.0, 2.8)      # lit rooms
	k.light(1.5, 5.6, -18.5, "#ffb35c", 9.0, 2.6)
	for c: Array in [[-19.5, -17.0, 1], [-20.5, 17.5, 0]]:
		var yaw := _to_pond(c[0], c[1])
		k.b("cottage", c[0], c[1], yaw, {"look": c[2]})
		var door := _on(c[0], c[1], yaw, Vector3(-0.4, 2.2, 4.4))
		k.light(door.x, door.y, door.z, WARM, 8.0, 1.8)
		k.light(c[0], 2.2, c[1], WARM, 7.0, 2.0)
		var pot := _on(c[0], c[1], yaw, Vector3(2.7, 6.9, -2.4))
		k.fx("smoke", pot.x, pot.y, pot.z, {"scale": 0.8})
	var by := _to_pond(20.0, -16.8)
	k.b("barn", 20.0, -16.8, by, {"look": 0})
	var bd := _on(20.0, -16.8, by, Vector3(0, 3.0, 6.4))
	k.light(bd.x, bd.y, bd.z, WARM, 10.0, 2.0)
	k.b("log_lodge", -24.6, 0.4, 90, {"look": 1})
	# the village's own houses (solid; the game snows on these)
	for h: Array in [["medieval/building_home_A_blue", -11.5, 23.5], ["medieval/building_lumbermill_blue", 25.0, 2.0],
			["medieval/building_home_B_blue", 21.0, 18.0], ["medieval/building_home_A_blue", 12.0, 24.5], ["medieval/building_church_blue", -9.6, -21.6]]:
		var yaw := _to_pond(h[1], h[2])
		k.m(h[0], h[1], h[2], yaw)
		var f := _on(h[1], h[2], yaw, Vector3(0.6, 2.2, 4.3))
		k.light(f.x, f.y, f.z, WARM, 8.0, 1.8)
	k.m("medieval/building_well_blue", 11.6, -10.6, 30, {"scale": 0.8})


# A fire on crossed logs in a ring of stones, benches all round with gaps between them.
func _fire(x: float, z: float) -> void:
	for i in 3:
		k.b("cabin_log_1", x, z, 60.0 * i, {"look": 5, "y": 0.02 + 0.13 * i, "loose": true, "scale": 0.8})
	k.fx("fire", x, 0.3, z, {"scale": 1.3})
	k.light(x, 1.3, z, "#ff9440", 14.0, 3.0)
	k.take(x, z, 2.0, 2.0, 0, "the fire")
	for i in 10:
		var v := Vector2.from_angle(TAU * i / 10.0) * 1.15
		k.g("edge_rocks", x + v.x, z + v.y, 0.72, 0.26, {"thick": 0.2, "yaw": 90.0 - 36.0 * i})
	for i in 6:
		var a := 60.0 * i   # (a gap toward the south, where the angels come from)
		var v := Vector2.from_angle(deg_to_rad(a)) * 3.4
		k.prop("bench" if i % 2 == 0 else "city/bench", x + v.x, z + v.y, fposmod(270.0 - a, 360.0))


# Firs shoulder to shoulder round the outside: the hamlet's end.
func _edge() -> void:
	var e := HALF - 1.9
	for r: Array in [[-HALF, -e, HALF, -e], [-e, -HALF + 3.6, -e, HALF - 3.6], [e, -HALF + 3.6, e, HALF - 3.6], [-HALF, e, HALF, e]]:
		_line("border_trees", r[0], r[1], r[2], r[3], 8.0, 3.8, "the firs")
	for g: Array in [[0, -43.5, 104, 17], [0, 43.5, 104, 17], [-43.5, 0, 17, 70], [43.5, 0, 17, 70]]:   # (snow under and behind them: the scenery's own ground is bare)
		k.g("grass", g[0], g[1], g[2], g[3], {"y": -0.11, "thick": 0.1, "grow": 0})


# Back yards between the houses: every run has a way round it at both ends.
func _hedges() -> void:
	for h: Array in [[-26.5, -10.6, -21.5, -7.2], [-28.0, 7.0, -21.6, 8.6], [-15.4, 25.6, -15.4, 29.2], [-14.6, -14.0, -13.4, -9.0],
			[12.6, -23.5, 12.6, -17.6], [22.0, -7.4, 28.0, -5.6], [21.6, 9.4, 28.2, 10.6], [6.0, 26.0, 6.0, 20.8], [15.2, 17.0, 16.4, 12.2],
			[-13.8, 13.0, -9.6, 16.8], [-24.6, -26.6, -17.6, -26.6], [22.8, 25.4, 28.0, 25.4], [-14.6, -4.4, -18.4, -1.6]]:
		_line("hedge_tall_snow", h[0], h[1], h[2], h[3], 1.9, 0.9, "hedge")


func _pines() -> void:
	k.b("winter_tree", 1.0, -10.6, 0, {"look": 0, "pad": 0.2})   # the decorated tree, at the head of the pond
	k.light(1.0, 2.4, -7.6, WARM, 8.0, 1.6)
	# warm rooms, seen through their windows
	for l: Array in [[-26.6, 2.2, -2.2, 2.4], [-23.6, 2.4, 1.6, 2.0], [20.0, 3.2, -16.8, 3.0]]:
		k.light(l[0], l[1], l[2], "#ffb35c", 9.0, l[3])
	var P := "halloween/tree_pine_green_"
	for t: Array in [["large", -13.4, -26.8], ["large", 12.0, -27.6], ["medium", -27.4, -21.8], ["large", -27.2, -12.6], ["medium", -13.0, -6.6], ["large", -27.4, 11.6],
			["medium", -28.2, 24.4], ["large", -22.4, 26.8], ["small", -5.8, 22.4], ["medium", 27.6, 13.8], ["large", 27.4, 22.6], ["medium", 17.0, 27.6],
			["large", 27.0, -25.6], ["small", 27.6, -9.6], ["medium", 14.0, -7.0], ["small", 14.6, 9.6], ["small", -15.0, 9.8], ["medium", 10.0, 14.8]]:
		k.m(P + str(t[0]), t[1], t[2], k.rng.randf() * 360.0)
	for t: Array in [[-12.8, 6.6, 0.8], [10.2, 10.6, 0.9], [13.6, 3.4, 0.8], [-9.6, -8.8, 0.9]]:
		k.m("medieval/rock_single_%s" % ["C", "D", "B", "E"][int(absf(t[0])) % 4], t[0], t[1], k.rng.randf() * 360.0, {"scale": t[2]})


func _lamps() -> void:
	for l: Array in [[-6.0, -13.2, 0], [8.0, -13.0, 0], [-11.6, -11.9, 45], [-16.4, 2.6, 90], [-13.6, 17.8, 130], [15.6, 6.0, 270], [16.6, -4.6, 270], [-16.6, -5.2, 90], [20.6, 12.0, 230]]:
		k.m("halloween/post_lantern_base", l[0], l[1], l[2], {"pad": 0.2})
		k.light(l[0], 2.3, l[1], WARM, 8.0, 1.6)


	# six more in a ring round the fire, a string of lights from each to the next
	for i in 6:
		var a := Vector2.from_angle(deg_to_rad(30.0 + 60.0 * i)) * 6.0
		var b := Vector2.from_angle(deg_to_rad(90.0 + 60.0 * i)) * 6.0
		k.m("halloween/post_lantern_base", 0.5 + a.x, 16.6 + a.y, fposmod(270.0 - (30.0 + 60.0 * i), 360.0), {"pad": 0.2})
		if i % 2 == 0:
			k.light(0.5 + a.x, 2.3, 16.6 + a.y, WARM, 8.0, 1.6)
		var c := (a + b) * 0.5
		k.other({"type": "building", "kind": "light_string", "look": 0, "pos": [snappedf(0.5 + c.x, 0.01), 2.3, snappedf(16.6 + c.y, 0.01)], "rot": [0, fposmod(-150.0 - 60.0 * i, 360.0), 0]})


func _snowmen() -> void:
	k.prop("snowman_demon", -4.4, 11.4, 20)      # these two look at the fire
	k.prop("snowman_angel", 5.2, 11.6, 340)
	for s: Array in [["snowman", 13.6, -1.4], ["snowman", -14.6, -1.0], ["snowman_angel", -5.6, -9.4], ["snowman_demon", 7.0, -9.6],
			["snowman", 15.6, 21.4], ["snowman_demon", -17.0, 23.6], ["snowman_angel", -24.4, 6.0], ["snowman", 22.0, -3.6], ["snowman", 10.0, -14.6]]:
		k.prop(s[0], s[1], s[2], fposmod(_to_pond(s[1], s[2]) + k.rng.randf_range(-35, 35), 360.0))
	# the snowball fight: two little forts of giant snowballs, ammunition behind them
	for f: Array in [[-12.6, 2.6, 0.0], [-19.8, 10.4, 200.0]]:
		for i in 4:
			var a := deg_to_rad(f[2] - 48.0 + 32.0 * i)
			k.prop("snowball_big", f[0] - 0.0 + cos(a) * 2.3, f[1] + sin(a) * 2.3)
		k.around(["snowball", "snowball_small", "snowball_small", "snowball_bare"], f[0], f[1], 0.0, 1.6, 0.2)
	k.around(["snowball_big", "snowball", "snowball_bare"], 17.0, 14.0, 1.0, 5.0)
	k.around(["snowball", "snowball_small", "snowball_big"], -5.0, -28.2, 0.5, 3.5)


func _small_things() -> void:
	# the woodpiles: at the sawmill, behind the houses
	for w: Array in [[18.4, 8.0, 20], [-26.6, 20.2, 80], [15.4, -24.6, 5], [-22.8, -23.8, 10], [-6.4, 27.8, 0]]:
		k.m("medieval/resource_lumber", w[0], w[1], w[2], {"scale": 0.8})
	for p: Array in [["tool_axe_block", 19.0, -1.2, 40], ["tool_sawhorse", 20.4, 3.4, 80], ["med_handcart", 14.6, -14.6, 120], ["med_stall", -8.4, 11.2, 145], ["med_stall", -11.2, 9.0, 130]]:
		k.prop(p[0], p[1], p[2], p[3])
	for q: Array in [["hay", 13.0, -13.0, 5.0], ["hay", 22.6, -8.6, 3.0], ["hay", 26.0, -13.0, 3.0]]:
		k.around([q[0], q[0]], q[1], q[2], 0.0, q[3])
	k.around(["med_casks", "barrel", "barrel", "crate"], 7.6, -17.4, 0.4, 3.4)
	k.around(["crate", "barrel", "med_sack", "halloween/lantern_standing"], -5.2, -16.4, 0.4, 3.4)
	k.around(["med_wheel", "crate", "tool_box_medieval", "med_bucket"], 25.0, -21.0, 0.5, 5.0)
	k.around(["bread_basket", "honey_pot", "med_apples", "crate"], -9.2, 9.4, 0.8, 3.6)
	# presents under the tree, more of them where people live, three sleds
	k.around(["winter_present_box", "winter_present_tall", "winter_present_flat", "winter_present_round", "winter_present_box", "winter_present_flat", "winter_present_tall", "winter_present_round"], 1.0, -10.6, 2.3, 3.7, 0.12)
	k.around(["winter_present_flat", "winter_present_box"], -6.8, 21.4, 0.0, 2.6, 0.3)
	k.around(["winter_present_tall", "winter_present_round"], 19.0, 12.8, 0.0, 2.6, 0.3)
	k.around(["winter_present_box", "winter_present_tall"], -17.0, 5.6, 0.0, 2.4, 0.3)
	for sl: Array in [[-8.8, -6.4, 60], [12.4, 6.6, 300], [-14.6, 20.6, 20]]:
		k.prop("winter_sled", sl[0], sl[1], sl[2])
	k.around(["barrel", "crate", "med_churn", "tool_axe_felling"], -24.0, 13.0, 0.5, 4.0)
	k.around(["crate", "med_sack", "halloween/lantern_standing_carriage"], -20.0, -11.0, 0.5, 3.6)
	k.around(["barrel", "med_bucket", "rocking_chair"], 17.6, 22.6, 0.5, 4.5)
	k.around(["crate", "barrel", "halloween/lantern_standing"], 25.6, 7.0, 0.5, 3.0)
	k.around(["crate", "dungeon/trunk_large_B", "med_sack"], -10.0, 27.6, 0.5, 4.0)
	k.around(["barrel", "med_churn", "snowball_bare"], 17.0, -26.0, 0.5, 4.0)
	k.around(["crate", "barrel", "snowball"], 26.0, -20.0, 0.5, 5.0)
	k.around(["med_casks", "crate", "med_bucket"], -28.6, 6.6, 0.0, 2.4, 0.3)
	for q: Array in [["med_tankard", 4.9, 16.2, 200], ["halloween/lantern_standing_victorian", -4.0, 19.6, 0], ["med_bucket", 4.7, 19.0, 40]]:
		k.prop(q[0], q[1], q[2], q[3])


# Something to be in every room.
func _indoors() -> void:
	k.fill("tavern", 9, ["med_tankard", "dungeon/bottle_A_brown", "winter_present_round", "dungeon/bottle_B_green", "dungeon/candle_triple", "med_tankard", "restaurant/jar_A_medium"], self)
	k.fill("cottage west", 1, ["flower_vase_roses"], self)
	k.fill("cottage west", 3, ["winter_present_box", "med_sack", "med_bucket"], self, 0.0, 0.3)
	k.fill("cottage south", 2, ["restaurant/jar_C_medium", "plush_raccoon"], self)
	k.fill("cottage south", 3, ["winter_present_tall", "med_churn", "crate"], self, 0.0, 0.3)
	k.fill("cabin", 3, ["winter_present_box", "med_tankard", "restaurant/jar_A_small", "winter_present_flat", "furniture/book_set", "dungeon/candle_triple"], self, 0.7, 2.0)
	k.fill("cabin", 2, ["med_bucket", "med_sack"], self, 0.4, 0.5)
	k.fill("barn", 6, ["hay", "med_bucket", "crate", "winter_sled", "barrel", "med_sack"], self, 0.0, 0.3)
