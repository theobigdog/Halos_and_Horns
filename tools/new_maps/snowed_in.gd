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
	# (Dec 24: what came later throws no dice of k's, so the hamlet above stays as it was)
	_sauna(17.3, 1.6, 270.0)
	_ice_hut(2.6, -1.6, 200.0)
	_wood_shed(-23.0, -23.7, 10.0)
	_market()
	_outhouses()
	_lived_in()
	k.shrine(-9.2, -2.5, 0.15, "the pond")   # (on the west bank of the pond)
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
	var e := HALF - 1.6   # (thick enough to fill to the edge: there was half a meter free behind the firs, and no way out of it)
	for r: Array in [[-HALF, -e, HALF, -e], [-e, -HALF + 3.6, -e, HALF - 3.6], [e, -HALF + 3.6, e, HALF - 3.6], [-HALF, e, HALF, e]]:
		_line("border_trees", r[0], r[1], r[2], r[3], 8.0, 4.4, "the firs")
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


# ---------------------------------------------------------------- Dec 24: more to hide in, and what people do here

# A piece at a spot in the metres of something standing at (x, z) and turned by yaw; `tip` tilts it first ([about x, about z]).
func _part(x: float, z: float, yaw: float, at: Vector3, p: Dictionary, turn := 0.0, tip := Vector2.ZERO) -> void:
	var q := _on(x, z, yaw, at)
	p["pos"] = [snappedf(q.x, 0.001), snappedf(q.y, 0.001), snappedf(q.z, 0.001)]
	p["rot"] = [tip.x, snappedf(fposmod(yaw + turn, 360.0), 0.1), tip.y]
	k.other(p)


# A length of board fence as a wall: middle, length, height, nice side to the wall's own +z once turned.
func _boards(x: float, z: float, yaw: float, at: Vector3, long: float, high: float, turn: float, style: int, color := "") -> void:
	var p := {"type": "ground", "look": k.GroundBlock.KINDS.keys().find("edge_privacy"), "size": [long, high, 0.17], "style": style}
	if color != "":
		p["color"] = color
	_part(x, z, yaw, at, p, turn)


# A roof of planks (the game snows on it), high in front, low behind: from z0 (back) to z1 (front), its top y0 and y1 there.
func _plank_roof(x: float, z: float, yaw: float, wide: float, z0: float, z1: float, y0: float, y1: float, halves := 1) -> void:
	var long := Vector2(z1 - z0, y1 - y0).length()
	var tilt := -rad_to_deg(atan2(y1 - y0, z1 - z0))
	for i in halves:
		_part(x, z, yaw, Vector3((i + 0.5) * wide / halves - wide * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5),
				{"type": "model", "model": "dungeon/floor_wood_large_dark", "size": [snappedf(wide / halves / 3.0, 0.001), 1.4, snappedf(long / 3.0, 0.001)]}, 0.0, Vector2(snappedf(tilt, 0.1), 0.0))


# A log sauna, 4.7 x 3.7 m, its doorway open to the pond and a jetty out onto the ice for the brave. Logs stack 0.3 m a course, walls across
# half a course higher (log_cabin.gd); two logs on end at each side of the door hide the short logs' second notch and carry the eave.
func _sauna(x: float, z: float, yaw: float) -> void:
	var wood := 0
	for n in 10:
		var y := -0.15 + 0.3 * n
		if n < 8:
			for sx: float in [-1.5, 1.5]:
				_part(x, z, yaw, Vector3(sx, y, 1.5), {"type": "building", "kind": "cabin_log_1", "look": wood})
		else:
			_part(x, z, yaw, Vector3(0, y, 1.5), {"type": "building", "kind": "cabin_log_4", "look": wood})
		if n < 9:
			_part(x, z, yaw, Vector3(0, y, -1.5), {"type": "building", "kind": "cabin_log_4", "look": wood}, 180.0)
		if n < 8:
			for sx: float in [-2.0, 2.0]:
				_part(x, z, yaw, Vector3(sx, y + 0.15, 0), {"type": "building", "kind": "cabin_log_3", "look": wood}, 90.0)
	for sx: float in [-2.0, 2.0]:   # (the rakes, up under the slope of the roof)
		_part(x, z, yaw, Vector3(sx, 2.40, 0), {"type": "building", "kind": "cabin_log_3", "look": wood}, 90.0, Vector2(0.0, -5.7))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [1.65, 1.35]:
			_part(x, z, yaw, Vector3(sx, 1.12, sz), {"type": "building", "kind": "cabin_log_2", "look": wood}, 90.0 if sz > 1.5 else 270.0, Vector2(0.0, 90.0))
	_plank_roof(x, z, yaw, 5.4, -2.35, 2.55, 2.49, 2.95, 2)
	_part(x, z, yaw, Vector3(0, -0.012, 0), {"type": "block", "size": [3.92, 0.1, 2.94], "color": "#8a6440"})   # (a block, its top 4 cm up: the game snows on floors of boards, indoors too)
	_part(x, z, yaw, Vector3(1.25, 0.04, -0.75), {"type": "building", "kind": "firepit_stone", "look": 2, "size": [0.8, 1.1, 0.8]})
	_part(x, z, yaw, Vector3(1.25, 2.9, -0.75), {"type": "cylinder", "size": [0.26, 1.3, 0.26], "color": "#34373c"})
	var pot := _on(x, z, yaw, Vector3(1.25, 3.6, -0.75))
	k.fx("smoke", pot.x, pot.y, pot.z, {"scale": 0.8})
	var glow := _on(x, z, yaw, Vector3(0.2, 1.7, -0.2))
	k.light(glow.x, glow.y, glow.z, "#ff9d4d", 5.0, 1.8)
	k.take(x, z, 5.0, 4.4, yaw, "the sauna")
	k.b("beach_jetty", 9.4, z, 90, {"look": 0, "y": -0.7, "loose": true})


# A red hut on the ice for whoever fishes there: boards on three sides and half the front, plank roof.
func _ice_hut(x: float, z: float, yaw: float) -> void:
	var red := "#a8382f"
	_boards(x, z, yaw, Vector3(0, 0.05, -1.1), 2.4, 2.05, 180.0, 7, red)
	_boards(x, z, yaw, Vector3(-1.2, 0.05, 0), 2.2, 2.05, 270.0, 7, red)
	_boards(x, z, yaw, Vector3(1.2, 0.05, 0), 2.2, 2.05, 90.0, 7, red)
	_boards(x, z, yaw, Vector3(-0.75, 0.05, 1.1), 0.9, 2.05, 0.0, 7, red)
	_plank_roof(x, z, yaw, 2.9, -1.45, 1.5, 1.98, 2.08)
	k.take(x, z, 2.6, 2.4, yaw, "the ice hut")


# Round the woodpile that was there: a roof over it on three walls of old boards, room to walk in beside the wood.
func _wood_shed(x: float, z: float, yaw: float) -> void:
	_boards(x, z, yaw, Vector3(0, 0, -1.35), 5.6, 2.1, 180.0, 6)
	_boards(x, z, yaw, Vector3(-2.8, 0, 0), 2.7, 2.1, 270.0, 6)
	_boards(x, z, yaw, Vector3(2.8, 0, 0), 2.7, 2.1, 90.0, 6)
	for sx: float in [-2.8, 0.0, 2.8]:
		_part(x, z, yaw, Vector3(sx, 1.12, 1.55), {"type": "building", "kind": "cabin_log_2", "look": 4}, 270.0, Vector2(0.0, 90.0))
	_plank_roof(x, z, yaw, 6.3, -1.75, 1.95, 1.97, 2.40, 2)


# The market by the fire: two tents with their fronts to it, warm lights from tent to tent.
func _market() -> void:
	for t: Array in [[9.3, 18.7, 270, 3], [-8.0, 18.3, 95, 6]]:
		k.m("medieval/tent", t[0], t[1], t[2], {"style": t[3], "pad": 0.1})
		k.light(t[0], 1.9, t[1], WARM, 5.0, 1.4)


func _outhouses() -> void:
	k.b("outhouse", 9.6, -24.2, 250, {"look": 0, "pad": 0.1})
	k.b("outhouse", 28.8, 17.2, 265, {"look": 1, "pad": 0.1})
	k.b("outhouse", -29.0, 14.6, 80, {"look": 0, "pad": 0.1})


# ---------------------------------------------------------------- the props of Dec 24, scene by scene: id, x, height, z, yaw
# Each was put on free, level floor by feeling for it (a rigid body with a wall or another prop inside it would jump when the round starts).
# To move one, change its numbers; tools/map_play_check.gd says whether it still lies still.

const THINGS := {
	"sauna": [
		["bench", 18.32, 0.04, 0.98, 90], ["bench", 17.19, 0.04, 0.44, 0], ["med_bucket", 17.66, 0.04, 1.9, 40], ["med_sack", 16.6, 0.04, 2.9, 65],
		["med_bucket", 16.91, 0.04, 2.21, 200]],
	"sauna yard": [
		["dungeon/barrel_large", 14.6, 0.0, 4.4, 328], ["med_bucket", 14.2, 0.0, 5.4, 60], ["bench", 14.9, 0.0, -0.6, 270],
		["halloween/lantern_standing", 14.91, 0.0, 0.64, 22], ["tool_axe_block", 16.4, 0.0, 5.0, 100], ["med_sack", 17.4, 0.0, 5.0, 10], ["barrel", 18.6, 0.0, 4.9, 207],
		["crate", 19.76, 0.0, 5.0, 12], ["med_bucket", 19.76, 0.9, 5.0, 313], ["crate", 16.4, 0.0, -1.7, 80], ["barrel", 17.52, 0.0, -1.8, 335],
		["winter_sled", 15.0, 0.0, -2.6, 70]],
	"ice hut": [
		["dungeon/stool", 2.9, 0.08, -1.3, 124], ["med_bucket", 2.0, 0.08, -2.0, 60], ["crate", 3.01, 0.08, -2.24, 20]],
	"ice fishing": [
		["dungeon/stool", 4.6, 0.08, 2.6, 89], ["med_bucket", 5.3, 0.08, 2.4, 107], ["winter_sled", 4.9, 0.08, 3.8, 100], ["dungeon/stool", -3.6, 0.08, 1.6, 34],
		["med_bucket", -4.3, 0.08, 1.8, 295], ["crate", -3.9, 0.08, 2.6, 40], ["dungeon/stool", -1.4, 0.08, -3.2, 22], ["med_bucket", -2.1, 0.08, -3.0, 328],
		["winter_sled", -4.2, 0.08, -2.4, 30], ["barrel", 5.0, 0.08, -2.2, 184], ["beach_cooler", 5.6, 0.08, 1.6, 200], ["beach_cooler", 1.4, 0.08, -3.6, 20],
		["snowball", -0.8, 0.08, 3.6, 305], ["snowball_small", 1.6, 0.08, 2.9, 83]],
	"shore": [
		["city/bench", -5.6, 0.0, -7.8, 30], ["bench", 5.8, 0.0, -8.0, 330], ["city/bench", 8.6, 0.0, -7.0, 315], ["bench", 8.6, 0.0, 9.8, 215],
		["city/bench", -5.2, 0.0, 9.9, 160], ["halloween/lantern_standing", 7.2, 0.0, -7.6, 87], ["halloween/lantern_standing_carriage", -7.2, 0.0, -7.0, 164],
		["halloween/lantern_standing", 7.2, 0.0, 10.4, 307], ["halloween/lantern_standing_victorian", -6.6, 0.0, 9.6, 121], ["med_bucket", 4.6, 0.0, -8.4, 64],
		["winter_sled", 11.6, 0.0, -5.4, 40], ["snowball_big", 13.2, 0.0, -4.0, 355], ["snowball", 12.11, 0.0, -3.19, 186], ["snowball_big", 11.8, 0.0, 8.0, 144],
		["snowball_small", 12.8, 0.0, 8.4, 345], ["med_sack", -13.2, 0.0, -2.4, 80], ["winter_sled", -13.4, 0.0, -3.6, 200]],
	"market east": [
		["dungeon/table_medium_tablecloth", 9.9, 0.0, 18.7, 90], ["bread_basket", 10.25, 0.75, 18.95, 90], ["cake_tiered", 9.6, 0.75, 18.45, 90],
		["med_stall", 12.6, 0.0, 17.6, 285], ["med_stall", 12.93, 0.0, 20.07, 270], ["crate", 7.2, 0.0, 21.0, 10], ["bread_basket", 7.2, 0.9, 21.0, 10],
		["med_apples", 7.28, 0.0, 20.0, 303], ["med_apples", 11.8, 0.0, 16.0, 326], ["restaurant/crate_potatoes", 8.13, 0.0, 16.37, 270],
		["restaurant/crate_carrots", 6.34, 0.0, 17.29, 250], ["barrel", 11.6, 0.0, 19.0, 47], ["med_casks", 12.4, 0.0, 14.4, 240], ["med_sack", 13.8, 0.0, 15.8, 200],
		["med_sack", 14.4, 0.0, 19.2, 20], ["cupcake_giant", 11.6, 0.0, 20.6, 270], ["donut_tower", 7.2, 0.0, 18.6, 270], ["winter_present_box", 8.6, 0.0, 21.0, 30],
		["winter_present_round", 12.8, 0.0, 16.1, 190], ["med_jar", 13.8, 0.0, 14.6, 154], ["honey_pot", 6.92, 0.0, 15.69, 270]],
	"market west": [
		["dungeon/table_medium_tablecloth", -8.6, 0.0, 18.3, 90], ["bread_basket", -8.95, 0.75, 18.05, 90], ["cake_tiered", -8.3, 0.75, 18.55, 90],
		["med_apples", -6.0, 0.0, 16.2, 256], ["restaurant/crate_carrots", -5.71, 0.0, 20.48, 90], ["restaurant/crate_potatoes", -5.72, 0.0, 17.54, 95],
		["honey_pot", -7.06, 0.0, 20.29, 100], ["med_jar", -10.6, 0.0, 18.4, 311], ["med_jar", -10.82, 0.0, 19.29, 15], ["cupcake_giant", -10.4, 0.0, 17.42, 275],
		["donut_tower", -7.0, 0.0, 15.9, 90], ["crate", -11.8, 0.0, 18.2, 25], ["barrel", -11.69, 0.0, 19.68, 215], ["med_stall", -7.0, 0.0, 13.8, 120],
		["med_apples", -8.4, 0.0, 13.9, 343], ["bread_basket", -5.7, 0.0, 12.8, 120], ["med_casks", -9.9, 0.0, 12.2, 140], ["med_cauldron", -4.44, 0.0, 17.4, 90],
		["med_sack", -10.9, 0.0, 11.4, 30], ["dungeon/barrel_small", -6.88, 0.0, 11.8, 256], ["winter_present_flat", -5.7, 0.0, 14.9, 100]],
	"fire": [
		["med_cauldron", 2.9, 0.0, 17.9, 40], ["flower_vase_roses", -4.2, 0.0, 13.0, 125], ["dungeon/stool", 3.6, 0.0, 14.8, 103], ["dungeon/stool", -2.4, 0.0, 18.6, 138],
		["dungeon/stool", -2.6, 0.0, 14.6, 346], ["tool_axe_block", -3.56, 0.0, 17.87, 80], ["med_tankard", -3.6, 0.0, 15.4, 120], ["med_tankard", -1.9, 0.0, 13.2, 60],
		["dungeon/barrel_small", 4.4, 0.0, 18.0, 320], ["med_sack", 4.6, 0.0, 15.2, 260], ["dungeon/stool", 0.5, 0.0, 20.0, 218]],
	"woodshed": [
		["tool_sawhorse", -24.6, 0.0, -21.6, 10], ["tool_axe_block", -21.0, 0.0, -22.6, 60], ["tool_saw_bow", -23.2, 0.0, -21.4, 60],
		["tool_axe_felling", -21.4, 0.0, -21.0, 30], ["dungeon/box_small", -26.29, 0.0, -23.19, 100], ["med_bucket", -21.6, 0.0, -22.0, 198],
		["med_sack", -25.2, 0.0, -22.6, 100]],
	"north-west": [
		["med_handcart", -27.6, 0.0, -25.0, 60], ["outhouse_prop_pine", -28.4, 0.0, -28.2, 60], ["outhouse_prop_barn", -26.0, 0.0, -28.8, 20],
		["barrel", -23.4, 0.0, -28.4, 330], ["barrel", -22.16, 0.0, -28.6, 119], ["crate", -21.12, 0.0, -28.12, 40], ["snowball_small", -21.12, 0.9, -28.12, 219],
		["tool_sawhorse", -18.6, 0.0, -28.4, 100], ["tool_axe_block", -17.4, 0.0, -28.2, 200], ["hay", -16.0, 0.0, -28.0, 30], ["snowball_big", -28.6, 0.0, -18.6, 326],
		["snowball", -27.68, 0.0, -17.8, 291], ["winter_sled", -25.6, 0.0, -19.0, 140], ["crate", -28.8, 0.0, -15.6, 20], ["med_churn", -28.8, 0.0, -14.6, 5]],
	"churchyard": [
		["halloween/gravestone", -15.8, 0.0, -20.6, 80], ["halloween/gravestone", -15.6, 0.0, -22.2, 95], ["halloween/gravestone", -15.8, 0.0, -23.9, 85],
		["halloween/gravestone", -9.6, 0.0, -27.4, 5], ["halloween/gravestone", -7.8, 0.0, -27.6, 355], ["halloween/gravestone", -11.2, 0.0, -28.6, 10],
		["halloween/gravemarker_A", -9.6, 0.0, -29.0, 0], ["halloween/gravemarker_A", -16.6, 0.0, -25.4, 90], ["halloween/gravemarker_B", -7.8, 0.0, -29.2, 0],
		["halloween/gravemarker_B", -17.0, 0.0, -23.2, 90], ["tool_spade_medieval", -10.8, 0.0, -26.8, 60], ["halloween/lantern_standing", -14.8, 0.0, -19.4, 120],
		["halloween/lantern_standing", -6.4, 0.0, -25.0, 1], ["city/bench", -9.2, 0.0, -15.9, 20], ["city/bench", -12.4, 0.0, -16.6, 40],
		["med_candles", -5.4, 0.0, -19.6, 60], ["med_candles", -11.6, 0.0, -17.8, 20]],
	"tavern yard": [
		["dungeon/barrel_large", 8.0, 0.0, -22.0, 132], ["dungeon/barrel_large", 9.6, 0.0, -21.4, 303], ["dungeon/barrel_small", 8.64, 0.0, -20.0, 304],
		["dungeon/keg", 11.16, 0.0, -18.8, 270], ["dungeon/keg", 11.04, 0.0, -20.33, 280], ["dungeon/box_large", 9.0, 0.0, -17.6, 20],
		["dungeon/box_small", 7.8, 0.0, -18.6, 50], ["med_sack", 7.61, 0.0, -15.92, 100], ["med_casks", -4.9, 0.0, -23.2, 90], ["crate", -4.8, 0.0, -21.8, 10],
		["crate", -4.9, 0.0, -24.8, 30], ["bench", 3.9, 0.0, -14.6, 0], ["bench", -0.8, 0.0, -14.9, 0], ["med_tankard", 5.12, 0.0, -14.5, 20],
		["barrel", -2.4, 0.0, -14.9, 169], ["barrel", 6.0, 0.0, -14.8, 91], ["halloween/lantern_standing_carriage", 6.8, 0.0, -13.4, 96]],
	"north": [
		["barrel", -0.6, 0.0, -26.0, 240], ["barrel", -1.49, 0.0, -26.52, 320], ["crate", -2.6, 0.0, -26.2, 20], ["med_bucket", -2.6, 0.9, -26.2, 62],
		["dungeon/box_large", -2.2, 0.0, -28.8, 40], ["dungeon/barrel_large", 7.6, 0.0, -26.0, 324], ["med_casks", 8.0, 0.0, -28.6, 200],
		["outhouse_prop_timber", 9.8, 0.0, -27.0, 200], ["snowball_big", 0.0, 0.0, -28.9, 153], ["winter_sled", 5.72, 0.0, -25.6, 80]],
	"barn": [
		["hay", 14.12, 0.0, -28.0, 10], ["hay", 15.32, 0.0, -28.4, 80], ["hay", 16.6, 0.0, -27.9, 5], ["med_wheel", 14.4, 0.0, -26.6, 100],
		["med_bucket", 17.8, 0.0, -27.6, 310], ["med_churn", 20.6, 0.0, -26.4, 72], ["tool_box_medieval", 21.6, 0.0, -27.2, 30], ["med_handcart", 22.6, 0.0, -25.0, 50],
		["hay", 24.2, 0.0, -23.6, 40], ["hay", 24.6, 0.0, -28.2, 15], ["barrel", 21.8, 0.0, -28.6, 38], ["barrel", 23.04, 0.0, -28.4, 320],
		["med_sack", 28.4, 0.0, -28.6, 200], ["crate", 28.8, 0.0, -22.8, 10], ["med_wheel", 28.8, 0.0, -17.6, 90], ["hay", 28.0, 0.0, -15.0, 80],
		["hay", 28.6, 0.0, -11.8, 30], ["med_churn", 24.4, 0.0, -12.0, 333], ["tool_spade_medieval", 23.2, 0.0, -10.8, 60], ["med_bucket", 25.0, 0.0, -11.4, 21],
		["tool_sawhorse", 24.0, 0.0, -10.4, 40], ["hay", 13.2, 0.0, -15.6, 40], ["med_sack", 12.0, 0.0, -14.2, 60], ["barrel", 14.8, 0.0, -11.8, 20],
		["crate", 16.0, 0.0, -10.4, 30], ["med_apples", 16.8, 0.0, -9.4, 178], ["winter_sled", 18.4, 0.0, -8.2, 100], ["hay", 19.8, 0.0, -7.4, 10]],
	"well": [
		["med_bucket", 9.4, 0.0, -12.6, 74], ["med_bucket", 13.8, 0.0, -9.8, 35], ["med_jar", 9.2, 0.0, -8.6, 342], ["med_jar", 14.2, 0.0, -10.6, 27],
		["winter_sled", 8.6, 0.0, -11.4, 160]],
	"sawmill": [
		["tool_sawhorse", 21.0, 0.0, -1.2, 70], ["tool_sawhorse", 21.0, 0.0, 1.2, 90], ["tool_axe_block", 20.72, 0.0, 5.2, 20], ["tool_saw_bow", 21.62, 0.0, 0.1, 100],
		["tool_box_medieval", 21.6, 0.0, -2.4, 40], ["med_workbench", 24.6, 0.0, -3.4, 10], ["med_workbench", 22.4, 0.0, 7.0, 190], ["med_handcart", 19.6, 0.0, -4.6, 100],
		["crate", 25.96, 0.0, -3.6, 20], ["med_bucket", 25.96, 0.9, -3.6, 264], ["barrel", 27.24, 0.0, -3.4, 317], ["barrel", 29.2, 0.0, -1.4, 187],
		["crate", 29.2, 0.0, 0.0, 80], ["med_sack", 29.3, 0.0, 1.4, 270], ["barrel", 29.2, 0.0, 4.6, 57], ["crate", 29.0, 0.0, 6.4, 20], ["med_sack", 26.6, 0.0, 7.4, 200],
		["med_wheel", 24.53, 0.0, 8.15, 10]],
	"south-east": [
		["winter_present_flat", 17.8, 0.0, 19.8, 40], ["snowball_big", 24.4, 0.0, 13.0, 26], ["snowball_small", 25.52, 0.0, 13.2, 105],
		["winter_sled", 23.12, 0.0, 12.12, 30], ["yard_birdhouse_cottage", 25.4, 0.0, 15.2, 220], ["bench", 24.8, 0.0, 19.8, 60], ["barrel", 26.2, 0.0, 18.4, 207],
		["outhouse_prop_barn", 29.0, 0.0, 19.8, 270], ["crate", 26.0, 0.0, 20.2, 40], ["med_churn", 24.8, 0.0, 21.6, 127], ["tool_axe_block", 24.0, 0.0, 23.2, 10],
		["crate", 23.2, 0.0, 28.2, 15], ["barrel", 24.4, 0.0, 28.4, 359], ["barrel", 25.32, 0.0, 27.6, 46], ["med_casks", 28.4, 0.0, 27.8, 200],
		["winter_present_box", 18.8, 0.0, 21.8, 30], ["rocking_chair", 17.2, 0.0, 23.6, 300], ["snowball", 18.0, 0.0, 25.2, 138], ["med_bucket", 20.0, 0.0, 26.6, 261],
		["med_handcart", 20.6, 0.0, 28.2, 90], ["outhouse_prop_pine", 14.2, 0.0, 28.6, 180], ["crate", 9.0, 0.0, 28.4, 30], ["dungeon/barrel_small", 7.88, 0.0, 28.0, 30],
		["med_sack", 7.8, 0.0, 26.6, 80], ["yard_birdhouse_barn", 8.2, 0.0, 23.6, 320], ["winter_present_tall", 9.2, 0.0, 22.4, 8], ["winter_sled", 15.4, 0.0, 23.2, 20]],
	"south-west": [
		["yard_birdhouse_cottage", -8.4, 0.0, 24.6, 50], ["rocking_chair", -8.27, 0.0, 22.75, 60], ["winter_sled", -13.6, 0.0, 27.6, 80],
		["snowball_big", -4.2, 0.0, 24.4, 110], ["snowball_small", -3.6, 0.0, 25.4, 10], ["barrel", -3.4, 0.0, 28.6, 86], ["med_churn", -9.8, 0.0, 28.6, 111],
		["crate", -12.6, 0.0, 28.8, 10], ["outhouse_prop_timber", -17.2, 0.0, 28.4, 170], ["med_sack", -16.8, 0.0, 26.4, 60], ["barrel", -19.0, 0.0, 28.6, 221],
		["barrel", -19.9, 0.0, 28.0, 214], ["crate", -25.4, 0.0, 28.4, 40], ["snowball", -26.6, 0.0, 27.2, 268], ["med_bucket", -18.6, 0.0, 24.4, 83],
		["yard_birdhouse_barn", -23.6, 0.0, 23.2, 60], ["tool_axe_block", -24.8, 0.0, 21.6, 30], ["tool_sawhorse", -24.4, 0.0, 20.0, 80],
		["med_handcart", -29.0, 0.0, 21.8, 90], ["med_churn", -28.8, 0.0, 17.4, 9], ["bench", -16.4, 0.0, 15.4, 55], ["winter_present_tall", -15.6, 0.0, 17.0, 37],
		["winter_present_flat", -16.0, 0.0, 19.6, 55], ["halloween/lantern_standing_carriage", -15.2, 0.0, 14.6, 39], ["med_bucket", -26.6, 0.0, 16.2, 247],
		["crate", -28.6, 0.0, 9.6, 80], ["hay", -27.98, 0.0, 5.49, 10]],
	"west": [
		["snowball_big", -17.4, 0.0, 8.6, 281], ["snowball_big", -16.8, 0.0, 11.8, 34], ["snowball", -17.8, 0.0, 12.6, 24], ["snowball_small", -16.2, 0.0, 7.6, 11],
		["snowman", -18.0, 0.0, 7.0, 90], ["winter_sled", -15.8, 0.0, 0.6, 20], ["city/bench", -17.41, 0.0, -0.46, 90], ["barrel", -17.9, 0.0, 4.2, 278],
		["med_sack", -17.89, 0.0, 3.31, 100], ["rocking_chair", -20.09, 0.449, -2.26, 90], ["rocking_chair", -20.09, 0.449, 3.34, 90],
		["tool_axe_block", -18.0, 0.0, -3.8, 60], ["crate", -19.6, 0.0, -6.6, 30], ["barrel", -18.4, 0.0, -7.2, 258], ["med_churn", -22.6, 0.0, -6.0, 137],
		["med_casks", -24.2, 0.0, -6.4, 0], ["crate", -26.6, 0.0, -6.2, 10], ["snowball_big", -29.0, 0.0, -7.4, 150], ["outhouse_prop_barn", -28.6, 0.0, -9.6, 80]],
	"north-west yard": [
		["bench", -16.6, 0.0, -12.4, 45], ["winter_present_box", -16.0, 0.0, -10.8, 258], ["winter_present_flat", -17.4, 0.0, -11.28, 40],
		["snowman", -22.4, 0.0, -12.4, 60], ["snowball_big", -23.8, 0.0, -11.8, 285], ["yard_birdhouse_cottage", -24.4, 0.0, -14.2, 60],
		["med_bucket", -16.4, 0.0, -8.4, 171], ["winter_sled", -11.0, 0.0, -13.6, 200], ["snowball_big", -10.6, 0.0, -6.2, 81], ["snowball", -11.4, 0.0, -7.4, 184],
		["barrel", -12.0, 0.0, -9.8, 159], ["crate", -10.96, 0.0, -10.4, 20]],
	"south": [
		["winter_sled", 2.71, 0.15, 8.92, 70], ["snowball_big", -1.68, 0.15, 8.78, 10], ["snowball", -0.63, 0.15, 8.87, 100], ["snowball_small", 1.47, 0.0, 9.83, 352],
		["crate", 3.7, 0.0, 22.9, 15], ["snowball_small", 3.7, 0.9, 22.9, 274], ["barrel", 4.62, 0.0, 23.6, 300], ["med_sack", -2.6, 0.0, 24.2, 40],
		["barrel", -2.4, 0.0, 25.2, 262], ["winter_sled", 4.2, 0.0, 25.2, 100], ["crate", 4.4, 0.0, 28.8, 40], ["med_bucket", -2.4, 0.0, 28.8, 224]],
	"tree": [
		["winter_present_round", 3.6, 0.0, -11.8, 246], ["winter_present_tall", 3.2, 0.0, -13.0, 222], ["winter_present_flat", -1.4, 0.0, -12.4, 60],
		["winter_present_box", 3.0, 0.0, -8.6, 20], ["winter_present_round", -2.9, 0.0, -8.9, 242], ["winter_present_tall", 4.8, 0.0, -10.8, 220],
		["halloween/lantern_standing_victorian", -3.6, 0.0, -11.6, 28], ["bench", 5.6, 0.0, -12.0, 270]],
	"in the tavern": [
		["barrel", -1.56, 0.6, -21.01, 90], ["med_casks", -1.66, 0.6, -18.75, 90], ["dungeon/stool", 2.77, 0.6, -19.35, 0], ["dungeon/barrel_small", 1.07, 0.6, -21.18, 0],
		["bench", 1.93, 0.6, -22.08, 180], ["crate", -1.11, 0.6, -23.33, 0], ["dungeon/stool", 2.1, 0.6, -20.7, 0], ["med_sack", 6.9, 0.0, -15.2, 0],
		["dungeon/bottle_B_green", 4.93, 0.6, -21.75, 90], ["dungeon/candle_triple", 5.69, 0.0, -24.37, 180], ["restaurant/jar_A_medium", -1.26, 0.6, -19.93, 270]],
	"in the west cottage": [
		["bookshelf_low_plain", -21.73, 0.15, -14.99, 138], ["rocking_chair", -22.03, 0.15, -17.43, 48], ["med_sack", -22.87, 0.15, -16.85, 48],
		["dungeon/trunk_medium_A", -22.48, 0.15, -15.85, 138], ["dungeon/stool", -20.28, 0.15, -19.7, 48], ["restaurant/jar_C_medium", -18.4, 0.15, -20.03, 318]],
	"in the south cottage": [
		["bookshelf_low_plain", -19.25, 0.15, 15.1, 308], ["rocking_chair", -19.32, 0.15, 19.99, 218], ["winter_present_box", -20.45, 0.15, 21.11, 218],
		["dungeon/trunk_medium_A", -21.39, 0.15, 20.17, 128], ["dungeon/stool", -21.57, 0.15, 14.66, 38], ["plush_raccoon", -21.09, 0.15, 20.78, 128]],
	"in the cabin": [
		["dungeon/trunk_large_B", -22.11, 0.45, -2.31, 270], ["bookshelf_low_plain", -27.38, 0.45, 0.34, 90], ["rocking_chair", -22.12, 0.45, 1.66, 270],
		["winter_present_tall", -25.96, 0.45, -0.16, 270], ["winter_present_box", -25.39, 0.5, 3.71, 180], ["crate", -22.09, 0.45, 3.75, 270],
		["med_sack", -28.33, 0.0, -2.75, 270], ["bench", -20.89, 0.449, -2.0, 90], ["dungeon/stool", -26.2, 0.45, -2.72, 0],
		["restaurant/jar_A_small", -27.36, 0.45, 2.67, 90], ["barrel", -28.51, 0.0, 2.67, 270]],
	"in the barn": [
		["hay", 18.79, 0.15, -22.14, 42], ["barrel", 15.92, 0.15, -18.6, 312], ["hay", 17.76, 0.15, -21.23, 42], ["med_churn", 25.46, 0.15, -17.44, 312],
		["med_wheel", 18.33, 0.0, -10.6, 312], ["crate", 24.06, 0.0, -20.54, 132], ["hay", 21.53, 0.15, -15.07, 222], ["tool_box_medieval", 13.73, 0.15, -17.04, 132],
		["med_bucket", 25.8, 0.0, -18.36, 132], ["med_sack", 16.46, 0.15, -19.39, 132], ["hay", 21.17, 0.0, -23.63, 132], ["crate", 18.66, 0.15, -12.01, 132],
		["tool_sawhorse", 15.39, 0.15, -15.35, 132], ["dungeon/barrel_large", 25.59, 0.15, -15.82, 222]],
}


func _lived_in() -> void:
	for scene: String in THINGS:
		for t: Array in THINGS[scene]:
			k.prop(t[0], t[1], t[3], t[4], t[2])
