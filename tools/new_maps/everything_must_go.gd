# Everything Must Go: a dead-end street on yard-sale morning, seven households with everything they own out on the grass. Writes the map
# (kit.gd: tools/previews/everything_must_go.json, or maps/ with --ship):
#   Godot --headless -s res://tools/new_maps/everything_must_go.gd -- --ship
# North is -z. The street comes in from the west (the angels' bus stands across its end) and runs into a circle at C, where two tube men
# dance on an island. North side: the retired adventurer, the band that broke up (two sales, one lawn), the baker; east: the demon who has
# just moved in, his gate behind the house (the demons start there); south: the collector, the family with the living room on the lawn, the
# kids with the tree house. An alley runs along the north, back yards joined by gates along the south, garages open front and back.
# Prices are on tables, signs and racks only: never on a prop.
extends SceneTree

const Pieces = preload("res://scripts/everything_must_go_pieces.gd")

const HALF := 31.0
const C := Vector2(6.0, 1.0)      # the circle
const ROUND := 7.4
const ISLAND := 2.9
const STEM := 3.5                 # half the street's width
const CORNER := 4.0               # the round corner between the two
const WALK := 1.75                # how far the sidewalk's outer edge is from the street's
const ALLEY := -25.4              # the back fences; the alley is north of them

const LAWN := 0.05
const TABLE := 0.780
const TEA := 0.755
const TEATABLE := 0.755

var k: RefCounted
var noise := FastNoiseLite.new()
# where a household's things are measured from: a place on the map and which way it looks (its own +z)
var o := Vector2.ZERO
var oy := 0.0
var garages := []                 # [middle, yaw]


func _initialize() -> void:
	_go.call_deferred()


# ---------------------------------------------------------------- the lie of the land

func street(x: float, z: float) -> float:   # metres outside the street (less than 0: on it)
	var q := Vector2(x, C.y + absf(z - C.y))   # (its south side is its north side, turned over)
	var f := corner()
	if q.x > f.x and q.y < f.y and (q - f).angle_to(C - f) > 0.0:   # the round corner where the street opens out into the circle
		return CORNER - q.distance_to(f)
	return minf(q.distance_to(Vector2(minf(x, C.x), C.y)) - STEM, q.distance_to(C) - ROUND)


# The middle of that round corner, on the south side.
func corner() -> Vector2:
	return Vector2(C.x - sqrt(pow(ROUND + CORNER, 2.0) - pow(STEM + CORNER, 2.0)), C.y + STEM + CORNER)


const DRIVES := [[-16.0, -11.6, -1.0, 2.05], [1.2, -11.8, -1.0, 2.05], [-3.6, 5.0, 14.4, 2.05]]   # [middle x, from z, to z, half as wide]

func drive(x: float, z: float) -> bool:
	for d: Array in DRIVES:
		if absf(x - d[0]) < d[3] and z > d[1] and z < d[2] and street(x, z) > WALK - 0.5:   # (the sidewalk runs on across it)
			return true
	return false


# Under a driveway or a garage, a hand's breadth in from its edge: no grass there, or its blades come up through the concrete.
func paved(x: float, z: float) -> bool:
	for d: Array in DRIVES:
		if absf(x - d[0]) < d[3] - 0.2 and z > d[1] and z < d[2]:
			return true
	return in_garage(x, z, 0.2)   # (the lawn runs in under the slab's edge: no crack to fall down)


# Front walks: [from, to, half as wide]
const WALKS := [[Vector2(-24.5, -10.6), Vector2(-24.5, -4.0), 0.6], [Vector2(-4.6, -11.0), Vector2(-4.6, -4.0), 0.6], [Vector2(11.4, -12.0), Vector2(9.1, -7.0), 0.6],
	[Vector2(21.6, 2.3), Vector2(14.6, 2.3), 0.7], [Vector2(-21.2, 13.4), Vector2(-21.2, 6.0), 0.6], [Vector2(-9.2, 13.8), Vector2(-9.2, 6.0), 0.6], [Vector2(6.8, 15.2), Vector2(6.8, 9.6), 0.6]]

func walk(x: float, z: float, less := 0.0) -> bool:
	var p := Vector2(x, z)
	for w: Array in WALKS:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) < w[2] - less:
			return true
	return false


func in_garage(x: float, z: float, less := 0.0) -> bool:
	for g: Array in garages:
		var q := (Vector2(x, z) - (g[0] as Vector2)).rotated(deg_to_rad(g[1]))
		if absf(q.x) < 2.85 - less and absf(q.y) < 3.2 - less:
			return true
	return false


func high(x: float, z: float) -> float:
	if in_garage(x, z):
		return 0.10
	if Vector2(x, z).distance_to(C) < ISLAND:
		return 0.20
	if street(x, z) < 0.12:
		return 0.02
	if street(x, z) < WALK:
		return 0.13
	if drive(x, z):
		return 0.08
	if walk(x, z):
		return 0.07
	if z < ALLEY:
		return 0.03
	return LAWN


# The demon's garden: cinders where he walked in from his gate and round his house, and the grass beside them withered.
func cinders(x: float, z: float, more := 0.0) -> bool:
	var p := Vector2(x, z)
	var way := p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(24.0, -27.0), Vector2(21.0, -8.0))) - 3.1
	var house := maxf(absf(x - 24.6) - 4.6, absf(z - 1.0) - 5.4)
	return minf(way, house) < 1.3 * noise.get_noise_2d(x * 7.0, z * 7.0) + more


# Whose grass it is: 0 the adventurer, 1 the band, 2 the baker, 3 the demon, 4 the collector, 5 the living room, 6 the kids
func whose(x: float, z: float) -> int:
	if x > 14.6 + 0.6 * noise.get_noise_2d(z * 6.0, 3.0) and z < 9.6 + 0.9 * noise.get_noise_2d(x * 6.0, 9.0) and (z > -9.5 or x > 18.6 + 0.8 * noise.get_noise_2d(z * 6.0, 7.0)):
		return 3
	if z < C.y:
		return 0 if x < -12.4 else (1 if x < 5.2 else 2)
	return 4 if x < -15.4 else (5 if x < 0.4 else 6)


# Lawn i's own grass; every second one (1, 3, 5) also runs in under its neighbours' edges, or bare ground shows where two meet.
func grass_of(i: int, x: float, z: float) -> bool:
	if whose(x, z) == i:
		return true
	return i % 2 == 1 and (whose(x - 0.5, z) == i or whose(x + 0.5, z) == i or whose(x, z - 0.5) == i or whose(x, z + 0.5) == i)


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


func _ground() -> void:
	paint("asphalt", -0.10, 0.12, Rect2(-34, -10, 50, 22), func(x: float, z: float) -> bool: return street(x, z) < 0.9, {"smooth": 1.0, "color": "#8f9096"}, 0.5)
	paint("sidewalk", -0.17, 0.30, Rect2(-34, -10, 52, 22), func(x: float, z: float) -> bool: return street(x, z) > 0.135 and street(x, z) < WALK, {"smooth": 1.0}, 0.25)   # (its edge lies under the curb's flat top)
	for d: Array in DRIVES:
		paint("concrete", -0.04, 0.12, Rect2(d[0] - 2.5, d[1] - 0.5, 5.0, d[2] - d[1] + 1.0), func(x: float, z: float) -> bool: return drive(x, z), {"blend": false, "smooth": 1.0}, 0.25)
	# the curb, all the way round: along the street, round the corner, about the circle
	var f := corner()
	var turn := absf(rad_to_deg(Vector2(0, -1).angle_to(C - f)))
	for side: float in [-1.0, 1.0]:
		k.g("edge_curb", (f.x - 34.0) * 0.5, C.y + side * (STEM + 0.10), f.x + 34.0, 0.36, {"y": 0.0, "thick": 0.15, "yaw": 0.0 if side < 0.0 else 180.0})
		var u := Vector2(0, -1).rotated(Vector2(0, -1).angle_to(C - f) * 0.5)
		var at := f + u * (CORNER - 0.10)
		u.y *= side
		k.g("edge_curb", at.x, C.y + (at.y - C.y) * side, deg_to_rad(turn) * (CORNER - 0.10), 0.36, {"y": 0.0, "thick": 0.15, "yaw": rad_to_deg(atan2(u.x, u.y)), "bend": -turn})
	var about := 360.0 - 2.0 * absf(rad_to_deg((f - C).angle_to(Vector2(-1, 0))))
	k.g("edge_curb", C.x + ROUND + 0.10, C.y, deg_to_rad(about) * (ROUND + 0.10), 0.36, {"y": 0.0, "thick": 0.15, "yaw": 270.0, "bend": about})
	for i in WALKS.size():
		var w: Array = WALKS[i]
		var c: Vector2 = (w[0] + w[1]) * 0.5
		var kind: String = ["crazy", "paving", "pavers", "lava_flags", "sidewalk", "pavers", "stepping_stones"][i]
		var box := Rect2(snappedf(c.x, 0.5) - 5.0, snappedf(c.y, 0.5) - 5.0, 10, 10)
		paint(kind, -0.23 if kind == "sidewalk" else -0.05, 0.30 if kind == "sidewalk" else 0.12, box, func(x: float, z: float) -> bool: return walk(x, z) and street(x, z) > WALK - 0.15 and absf(x - c.x) < 4.5, {"smooth": 1.0}, 0.25)
	# the lawns, each kept (or not) in its own way
	var kinds := [["grass", 13, "#d8d69a"], ["grass", 10, "#d3d6a8"], ["grass", 6, "#dbeeb0"], ["grass", 11, "#ffc868"], ["grass", 21, "#cdeaa4"], ["grass", 7, "#e2eab0"], ["grass", 9, "#e6e2a2"]]
	for i in kinds.size():
		var more := {"smooth": 1.0}
		if kinds[i][1] >= 0:
			more["grow"] = kinds[i][1]
			more["color"] = kinds[i][2]
		var box: Rect2 = [Rect2(-34, -26, 22, 26), Rect2(-13, -26, 19, 26), Rect2(4, -26, 16, 26), Rect2(13, -34, 21, 45), Rect2(-34, 1, 20, 33), Rect2(-17, 1, 19, 33), Rect2(-1, 1, 35, 33)][i]
		paint(kinds[i][0], -0.075 if i % 2 == 1 else -0.07, 0.12, box, func(x: float, z: float) -> bool:
			return grass_of(i, x, z) and street(x, z) > 0.8 and (z > ALLEY or i == 3) and not walk(x, z, 0.3) and not paved(x, z) and not (i == 3 and cinders(x, z)), more)
	paint("hell_cinders", -0.08, 0.12, Rect2(13, -34, 21, 45), func(x: float, z: float) -> bool: return whose(x, z) == 3 and street(x, z) > 0.8 and cinders(x, z, 0.6) and not walk(x, z, 0.3), {"smooth": 1.0})
	paint("gravel", -0.09, 0.12, Rect2(-34, -34, 54, 10), func(x: float, z: float) -> bool: return z < ALLEY and whose(x, z) != 3, {"smooth": 1.0, "color": "#cfc4b2"})
	# the island: a round bed with a curb of stones
	k.g("grass", C.x, C.y, ISLAND * 2.0 - 0.3, ISLAND * 2.0 - 0.3, {"y": 0.0, "thick": 0.20, "round": 100, "grow": 6, "color": "#dbeeb0", "blend": false})
	var n := 12
	for i in n:
		var a := TAU * i / n
		k.g("edge_stone", C.x + cos(a) * (ISLAND - 0.1), C.y + sin(a) * (ISLAND - 0.1), TAU * ISLAND / n + 0.02, 0.24, {"y": 0.0, "thick": 0.26, "yaw": 90.0 - rad_to_deg(a)})


# ---------------------------------------------------------------- hands

func home(x: float, z: float, yaw: float) -> void:
	o = Vector2(x, z)
	oy = yaw


func w(x: float, z: float) -> Vector2:
	return o + Vector2(x, z).rotated(-deg_to_rad(oy))


func p(id: String, x: float, z: float, yaw := 0.0, y := 0.0, more := {}) -> void:
	var q := w(x, z)
	k.prop(id, q.x, q.y, fposmod(oy + yaw, 360.0), y, more)


func b(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	var q := w(x, z)
	if "/" in kind:
		k.m(kind, q.x, q.y, fposmod(oy + yaw, 360.0), more)
	else:
		k.b(kind, q.x, q.y, fposmod(oy + yaw, 360.0), more)


# A folding table (its cloth and price: Pieces.TABLES) and what is on it: [id, across, toward the buyer, turn, up].
func table(look: int, x: float, z: float, yaw: float, goods: Array) -> void:
	b("folding_table", x, z, yaw, {"look": look, "pad": 0.05})
	var was := [o, oy]
	home(w(x, z).x, w(x, z).y, fposmod(oy + yaw, 360.0))
	for g: Array in goods:
		p(g[0], g[1], g[2], g[3] if g.size() > 3 else 0.0, TABLE + (float(g[4]) if g.size() > 4 else 0.0))
	home(was[0].x, was[0].y, was[1])


func says(look: int, x: float, z: float, yaw := 0.0) -> void:
	b("sale_sign", x, z, yaw, {"look": look, "pad": 0.05})


# These in a line from one place to another, each turned by yaw (and a hair of its own).
func row(ids: Array, x0: float, z0: float, x1: float, z1: float, yaw := 0.0, sloppy := 4.0) -> void:
	for i in ids.size():
		if ids[i] == "":
			continue
		var t := 0.5 if ids.size() == 1 else float(i) / (ids.size() - 1)
		p(ids[i], lerpf(x0, x1, t), lerpf(z0, z1, t), yaw + k.rng.randf_range(-sloppy, sloppy))


# A garage and what is in it, in its own metres (front +z): shelves along -x (boards at 0.42, 1.14, 1.86), bench along +x (0.94).
func garage(x: float, z: float, yaw: float, look: int, shelf: Array, bench: Array) -> void:
	home(x, z, yaw)
	b("yard_garage", 0, 0, 0, {"look": look, "loose": true, "y": -high(x, z)})
	var step := w(0, -3.55)   # a doorstep at the back door
	k.g("concrete", step.x, step.y, 1.5, 0.9, {"y": -0.05, "thick": 0.13, "yaw": yaw})
	for s: Array in [[Vector2(-2.75, 0), 0.3, 6.4], [Vector2(2.75, -1.35), 0.3, 3.4], [Vector2(2.75, 2.6), 0.3, 1.2], [Vector2(-2.4, -1.45), 0.5, 3.0], [Vector2(2.4, -1.35), 0.6, 3.2]]:
		var q := w(s[0].x, s[0].y)
		k.take(q.x, q.y, s[1], s[2], yaw, "a garage")
	for s: Array in shelf:   # [id, how far along (-2.8 back .. -0.1 front), which board, turn]
		p(s[0], -2.41, s[1], 90.0 + (float(s[3]) if s.size() > 3 else 0.0), [0.32, 1.04, 1.76][s[2]] + 0.004)   # (its floor is 0.10 up)
	for s: Array in bench:
		p(s[0], 2.38, s[1], 270.0 + (float(s[2]) if s.size() > 2 else 0.0), 0.844)


# A tree: its crown may hang over things, its trunk takes the room. In the map's own metres.
func tree(kind: String, x: float, z: float, yaw := 0.0, big := 1.0, trunk := 1.1) -> void:
	k.b(kind, x, z, yaw, {"scale": big, "loose": true})
	k.take(x, z, trunk, trunk, yaw, kind)


func fence(x0: float, z0: float, x1: float, z1: float, style: int, tall := 1.9) -> void:
	var a := Vector2(x0, z0)
	var c := Vector2(x1, z1)
	var yaw := rad_to_deg(atan2(-(c.y - a.y), c.x - a.x))
	var m := (a + c) * 0.5
	k.g("edge_privacy", m.x, m.y, a.distance_to(c), 0.17, {"thick": tall, "yaw": yaw, "style": style})
	k.take(m.x, m.y, a.distance_to(c), 0.3, yaw, "a fence")


func gate(x: float, z: float, yaw: float, wood: int) -> void:
	k.m("yard/privacy_gate_open", x, z, yaw, {"loose": true, "look": wood})


# ---------------------------------------------------------------- the households

func _adventurer() -> void:
	k.b("cottage", -23.2, -14.5, 0.0, {"look": 3})
	garage(-16.0, -14.0, 0.0, 2, [["potion_jar_tall", -2.4, 2], ["potion_jar_squat", -1.8, 2], ["med_tankard", -1.3, 1], ["med_tankard", -0.85, 1], ["books", -0.3, 1], ["furniture/book_set", -2.3, 1], ["weapon_shield_round", -2.2, 0], ["dungeon/trunk_small_A", -0.9, 0], ["dungeon/candle_triple", -0.6, 2]],
			[["tool_hammer_smith", -2.2, 0], ["tool_hammer_smith", -0.8, 0]])
	p("tool_anvil", 0.75, -1.9, 20)
	p("dungeon/barrel_large", -1.2, -2.4, 0)
	p("med_casks", 1.9, 1.5, 270)
	p("med_handcart", -1.75, 1.9, 60)
	home(-23.2, -5.0, 0.0)
	says(7, 4.1, 0.0, 8)
	table(1, -4.3, -0.9, 0, [["weapon_shield_round", -0.45, 0.0, 10], ["weapon_shield_heater", 0.46, 0.0, 0]])
	table(2, 1.35, -0.9, 0, [["weapon_sword", -0.05, 0.18, 2], ["weapon_sword", 0.0, -0.16, 180]])
	table(1, -4.3, -3.0, 0, [["weapon_shield_heater", -0.46, 0.0, 0], ["weapon_shield_round", 0.45, 0.0, -20]])
	table(2, 1.35, -3.0, 0, [["potion_jar_tall", -0.65, -0.05], ["potion_jar_squat", -0.12, 0.0], ["potion_jar_tall", 0.35, -0.05], ["potion_jar_tall", 0.72, 0.03]])
	row(["weaponrack_armed", "weaponrack_armed", "weaponrack_armed"], -5.5, -5.1, -2.8, -5.1, 0, 2)
	row(["med_dummy", "medieval/target", "med_dummy"], 0.9, -5.0, 3.15, -4.9)
	# chests by size, down the side of the driveway
	for e: Array in [["dungeon/chest_gold", -5.1], ["dungeon/trunk_large_A", -3.65], ["dungeon/trunk_large_A", -2.3], ["dungeon/trunk_medium_A", -1.25], ["dungeon/trunk_small_A", -0.5]]:
		p(e[0], 4.2, e[1], 90 + k.rng.randf_range(-2, 2))
	row(["medieval/flag_red", "medieval/flag_red"], -5.6, -0.2, -5.6, -2.0, 90)
	# the back yard: a forge fire gone cold, wood to split
	home(-22.0, -21.5, 0.0)
	b("firepit_stone", 0.0, 0.6)
	row(["med_cauldron", "med_casks", "hay"], -3.2, -0.6, -1.5, 1.6, 30, 30)
	p("medieval/target", 3.0, -1.4, 200)
	p("hay", 4.6, -1.6, 85)
	p("dungeon/barrel_large", 1.8, 1.9, 0)
	tree("oak", -26.8, -21.8, 40, 0.8)


func _band() -> void:
	k.b("townhouse", -6.6, -15.6, 0.0, {"look": 2})
	garage(1.2, -14.2, 0.0, 1, [["band_tambourine", -2.4, 1], ["books", -1.5, 1], ["band_accordion", -0.6, 1, 0], ["furniture/book_set", -2.3, 2], ["party_disco_ball", -1.1, 2], ["band_lute", -2.2, 0], ["band_lute", -0.8, 0]],
			[["band_trumpet", -2.3, 0], ["band_violin", -1.0, 0]])
	b("dance_floor", 0.0, 0.2, 0, {"scale": 0.58, "loose": true, "y": 0.0, "power": 1})
	b("disco_ball", 0.0, 0.25, 0, {"loose": true, "y": 3.94, "power": 1})
	b("power_lever_wall_modern", 2.68, 0.55, 270, {"loose": true, "y": 1.05, "power": 1})
	p("furniture/couch", -2.0, 1.55, 90)
	p("band_bass", 0.9, -2.4, 0)
	p("band_synth", -0.9, -2.5, 0)
	# one lawn, two sales: a picket fence down the middle, because they are not speaking
	home(-7.6, -7.5, 0.0)
	k.g("edge_fence", -7.7, -7.6, 6.2, 0.12, {"thick": 0.62, "yaw": 90.0})
	k.take(-7.7, -7.6, 6.2, 0.3, 90.0, "the picket fence")
	says(12, -3.4, 2.5, -8)
	says(13, 1.55, 2.5, 6)
	says(9, -0.75, 2.55, 0)
	row(["band_bassdrum", "band_snare", "band_guitar", "band_guitar"], -3.8, 0.9, -1.0, 0.9)
	row(["band_synth", "band_tuba", "band_bass"], -3.6, -0.9, -1.1, -0.9)
	table(4, -2.6, -2.7, 0, [["band_trumpet", -0.4, 0.05, 8], ["band_tambourine", 0.35, 0.05], ["band_tambourine", 0.72, -0.12]])
	row(["band_guitar", "band_snare", "band_accordion"], 0.75, 0.9, 1.75 + 0.55, 0.9)
	row(["band_bassdrum", "band_tuba"], 0.9, -0.9, 2.1, -0.9)
	table(2, 1.35, -2.7, 0, [["band_violin", -0.42, 0.0, 5], ["band_lute", 0.42, 0.0, -6]])
	# the right side of the front walk: what neither of them wants
	home(-2.4, -7.5, 0.0)
	b("clothes_rack", 0.0, -0.2, 90, {"look": 1})
	p("band_organ", 0.2, -2.7, -20)
	p("band_harpsichord", -0.2, 2.2, 160)
	# indoors: boxes, half packed
	home(-6.6, -15.6, 0.0)
	for e: Array in [["city/box_A", 0.4, -2.2, 15, 0.0], ["city/box_B", 1.4, -2.4, -20, 0.0], ["furniture/armchair", 2.2, 0.7, 250, 0.0], ["furniture/lamp_standing", 2.9, 1.9, 0, 0.0], ["furniture/table_low", 0.3, 0.6, 5, 0.0],
			["furniture/bed_single_A", -1.5, -2.2, 90, 3.3], ["furniture/cabinet_small", 1.0, -2.6, 0, 3.3], ["band_guitar", 2.6, 0.2, 260, 3.3], ["dungeon/trunk_medium_A", -0.4, 1.9, 30, 3.3], ["books", 1.4, 2.3, 20, 3.3]]:
		p(e[0], e[1], e[2], e[3], 0.10 + e[4])
	# the back yard
	home(-6.6, -22.5, 0.0)
	b("picnic_table", 1.6, 0.4, 12)
	row(["pool_lawn_orange", "pool_lawn_orange"], -2.6, 0.6, -1.3, 0.9, 30, 20)
	b("firepit_bowl", -2.2, -0.9)
	p("beach_cooler", -3.7, 0.2, 60)
	p("band_guitar", -0.4, -1.4, 10)


func _baker() -> void:
	k.b("cottage", 12.5, -16.0, 339.0, {"look": 2})
	home(12.5, -16.0, 339.0)
	says(8, -4.0, 8.0, 10)
	table(3, -5.0, 6.4, 0, [["cake_layer", -0.5, 0.0], ["bakery_macarons", 0.08, 0.05], ["cake_layer", 0.6, 0.0, 40]])
	table(1, -2.7, 6.4, 0, [["cupcake_giant", -0.6, 0.0], ["cupcake_giant", 0.0, 0.0, 50], ["donut_tower", 0.6, 0.0]])
	table(3, 0.7, 6.4, 0, [["pie_cherry", -0.45, 0.0], ["pie_cherry", 0.45, 0.0, 30]])
	table(6, 3.0, 6.4, 0, [["bakery_croissants", -0.45, 0.0], ["bread_basket", 0.45, 0.0]])
	row(["restaurant/oven", "restaurant/stove_single", ""], -5.6, 3.6 + 0.2, -2.2 + 0.1, 3.6 + 0.2, 0, 2)
	p("restaurant/fridge_A", -2.1, 3.4, k.rng.randf_range(-2, 2))   # (its back in line with theirs: it is half as deep)
	row(["stand_mixer", "stand_mixer", "apron_bakers_gingham", "apron_bakers_gingham"], 1.2, 4.35, 3.8, 4.35, 0, 6)
	p("cake_tiered", -1.0, 4.6)
	p("flour_sack", 4.9, 4.9, 12)
	p("flour_sack", 4.95, 4.87, 100, 0.165)
	p("flour_sack", 5.3, 3.7, 40)
	# lemonade across the street: the kids have a stand of their own
	home(2.5, 11.4, 190.0)
	says(15, -1.5, 0.9, 10)
	table(3, 0.0, 0.4, 0, [["donut_tower", -0.5, 0.0], ["restaurant/jar_A_large", 0.1, 0.05], ["restaurant/jar_A_large", 0.6, -0.05]])
	p("yard_umbrella_yellow", 1.35, 0.1)
	p("yard_chair_white", -0.3, -0.8, 5)
	# indoors
	home(12.5, -16.0, 339.0)
	for e: Array in [["furniture/table_medium", 0.7, -0.6, 0], ["furniture/chair_A", -0.7, -0.5, 90], ["flour_sack", 2.4, 1.6, 60], ["flour_sack", -1.9, -1.8, 5]]:
		p(e[0], e[1], e[2], e[3], 0.10)
	p("bakery_macarons", 0.9, -0.6, 25, 0.10 + TEATABLE)
	# the garden behind: beehives, a rose arch
	home(12.0, -22.8, 0.0)
	b("flowers_rose_arch", -4.6, 1.3, 90)
	row(["beehive", "beehive", "beehive"], -2.2, -1.2, 0.6, -1.2, 0, 10)
	row(["yard_birdhouse_cottage", "flower_pot_geraniums"], 2.6, -1.3, 4.3, -1.2)
	b("flowers_bed_round", 2.0, 0.9)
	p("flower_pot_geraniums", -0.8, 0.4)
	p("yard_chair_white", 0.5, 0.9, 200)


func _demon() -> void:
	home(25.0, 1.0, 270.0)
	b("hell_cottage", 0, 0)
	b("hell_brazier", -0.1, 4.3 + 0.2, 0, {"pad": 0.0})
	b("hell_brazier", 2.7, 4.3 + 0.2, 0, {"pad": 0.0})
	says(11, 0.1, 8.9, 0)
	says(10, 3.4, 8.7, -6)
	table(4, 5.0, 7.8, 0, [["halloween/skull", -0.52, 0.0, 10], ["halloween/skull", 0.2, 0.0, -14], ["dungeon/candle_triple", 0.72, 0.0]])
	table(4, 5.0, 5.7, 0, [["potion_eye_jar", -0.6, 0.0], ["potion_eye_jar", -0.04, 0.0, 70], ["halloween/skull", 0.56, 0.0, 20]])
	row(["evil_pot_watchers", "evil_pot_gnasher", "evil_pot_watchers", "evil_pot_gnasher"], 7.2, 8.6, 7.2, 5.0, 0, 20)
	row(["halloween/coffin", "halloween/coffin_decorated", "halloween/coffin"], -6.4, 6.4, -2.5, 6.4, 0, 2)
	row(["halloween/gravestone", "halloween/gravemarker_A", "halloween/gravestone", "halloween/gravemarker_A"], -7.0, 4.3, -2.5, 4.3, 0, 3)
	row(["powder_keg", "powder_keg", "powder_keg"], -4.8, 8.6, -2.5, 8.75, 0, 8)
	p("jack_o_lantern_grin", 0.25, 5.6, 5)
	p("jack_o_lantern_grin", 2.4, 5.7, -10)
	b("evil_tree_small", 5.4, 3.6, 30)
	k.b("evil_bush_med", 20.4, -4.7, 0, {"loose": true})
	says(14, -6.2, 8.8, 12)
	# behind: the way he came, and what he has not unpacked
	home(24.0, -25.0, 0.0)
	b("hell_gate", 0.0, 0.0, 0, {"pad": 0.0})
	home(24.0, -15.0, 0.0)
	tree("evil_tree_med", 27.6, -12.6, 200, 0.9)
	b("fountain_small_evil", -5.2, 6.0, 0)
	for e: Array in [["evil_lily", -7.3, 3.4], ["evil_rose", -6.5, 3.4], ["evil_lily", -5.7, 3.4], ["evil_rose", -4.9, 3.4], ["evil_snapper", -7.3, 8.4], ["evil_toadstools", -6.5, 8.4], ["evil_snapper", -5.7, 8.4], ["evil_toadstools", -4.9, 8.4]]:
		b(e[0], e[1], e[2], 40.0 * e[1], {"pad": 0.0})
	row(["halloween/lantern_standing_gothic", "med_cauldron", "med_cauldron", "halloween/lantern_standing_gothic"], 0.6, 2.6, 3.9, 2.6, 0, 8)
	row(["med_cage", "med_cage", "med_cage"], 5.3, -0.2, 5.3, 3.4, 90, 4)
	row(["halloween/pumpkin_orange", "halloween/pumpkin_orange", "jack_o_lantern_grin", "halloween/pumpkin_orange"], -7.2, 0.8, -4.6, 0.9, 0, 60)
	row(["bookcase_tall_hell", "bookcase_tall_hell"], 5.6, -3.1, 5.6, -1.9, 270, 2)
	row(["city/box_A", "city/box_B"], 4.4, -3.4, 3.4, -3.6, 0, 30)
	p("city/box_B", 4.4, -3.4, 25, 0.80)
	p("halloween/coffin_decorated", 2.2, 5.6, 100)
	p("pool_ducky_devil", -5.2, 7.6, 40)
	b("hell_path_light", -3.4, 5.2)
	b("hell_path_light", -1.2, 5.6)
	b("evil_bush_large", -4.6, -2.4)
	b("evil_grass_giant", 5.7, 5.2)
	p("outhouse_prop_hell", -4.2, -4.3, 90)


func _collector() -> void:
	k.b("holy_cottage", -22.5, 17.0, 180.0)
	home(-22.5, 7.0, 180.0)   # (across: +x is west)
	says(6, 6.0, 0.1, -8)
	says(17, -5.6, 0.1, 8)
	table(5, 4.2, -1.3, 0, [["books", -0.6, 0.0, 5], ["furniture/book_set", 0.0, 0.0], ["books", 0.6, 0.0, -8]])
	table(5, 1.95 - 0.0, -1.3, 0, [["furniture/pictureframe_standing_A", -0.6, 0.0], ["furniture/pictureframe_standing_A", 0.0, 0.0], ["furniture/pictureframe_standing_A", 0.6, 0.0]])
	table(5, -3.3, -1.3, 0, [["flower_vase_roses", -0.65, 0.0], ["furniture/lamp_table", 0.0, 0.0], ["flower_vase_roses", 0.65, 0.0]])
	row(["flower_pot_geraniums", "flower_bucket_tulips", "flower_pot_geraniums", "flower_bucket_tulips"], -5.0, -1.2, -6.0, -3.9, 0, 10)
	row(["bookcase_tall_plain", "bookcase_tall_plain", "bookcase_tall_plain"], 5.6, -3.4, 2.9 + 0.2, -3.4, 0, 0.5)
	row(["bookshelf_low_plain", "bookshelf_low_plain"], 5.4, -5.0, 4.0 + 0.1, -5.0, 0, 0.5)
	row(["furniture/lamp_standing", "furniture/lamp_standing"], 1.2, -3.5, 0.2, -3.5, 0, 0.5)
	row(["rocking_chair", "rocking_chair"], -2.6, -3.7, -4.0, -3.7, 0, 3)
	row(["yard_birdhouse_cedar", "yard_birdhouse_cottage", "yard_birdhouse_cottage"], 2.4, -5.1, 0.2 + 0.2, -5.1, 0, 0.5)
	row(["pot", "pot"], -2.6, -5.3, -4.2, -5.3)
	# behind: roses, a bench, a fountain that works
	home(-22.5, 25.0, 0.0)
	b("fountain_small_holy", 0.5, 0.0)
	for e: Array in [["flowers_roses_white", -2.0, -2.9], ["flowers_roses_yellow", -1.0, -3.0], ["flowers_roses_white", 2.2, -3.0], ["divine_lilies", 3.2, -2.9], ["flowers_lavender", -3.6, 2.2], ["flowers_lavender", -2.6, 2.4], ["flowers_hollyhocks", 4.6, 2.3], ["flowers_hollyhocks", 5.6, 2.0]]:
		b(e[0], e[1], e[2], 0, {"pad": 0.0})
	p("city/bench", 0.4, 2.3, 180)
	p("furniture/armchair", -3.6, -0.4, 80)
	p("yard_birdhouse_cedar", 3.1, 1.3, 30)
	p("flower_bucket_tulips", 2.9, -0.7)
	p("pool_ducky_angel", 1.9, 1.0, 200)
	tree("birch", -28.2, 26.2)


func _living_room() -> void:
	k.b("cottage", -10.5, 17.5, 180.0, {"look": 1})
	garage(-3.6, 17.2, 180.0, 5, [["sport_volleyball", -2.4, 0], ["sport_basketball", -1.75, 0], ["sport_basketball", -0.6, 0], ["tool_paint_red", -2.5, 2], ["tool_paint_white", -1.9, 2], ["tool_box", -0.6, 1], ["winter_present_box", -2.2, 1], ["books", -0.8, 2]],
			[["tool_hammer_smith", -2.4, 0], ["tool_box", -1.3, 0]])
	p("sport_bicycle", 1.55, 2.0, 80)
	p("wheelie_bin", -2.2, 1.7, 90)
	p("winter_sled", -0.9, -2.3, 80)
	# the lawn, room by room, as it stood indoors
	home(-10.4, 6.6, 180.0)   # (across: +x is west)
	says(2, 4.6, 0.3, -6)
	says(16, 0.3, 0.35, 5)
	b("furniture/rug_rectangle_A", 3.0, -2.6, 0, {"loose": true, "scale": 1.1})
	p("furniture/couch", 3.0, -4.3, 0)
	p("furniture/table_low", 3.0, -2.6, 0, 0.035)
	p("furniture/armchair", 4.9, -2.5, 270)
	p("furniture/lamp_standing", 4.9, -4.3)
	p("bookcase_tall_plain", 1.2, -4.5, 0)
	p("flower_vase_roses", 3.0, -2.6, 0, 0.415)
	b("furniture/rug_oval_A", -3.4 + 0.2, -5.2, 0, {"loose": true})
	p("furniture/bed_double_A", -3.3, -4.5, 180)
	p("furniture/cabinet_small", -1.7 + 0.0, -5.2, 180)
	p("furniture/lamp_table", -1.7, -5.2, 0, 0.755)
	p("furniture/table_medium_long", -3.2, -1.6, 0)
	row(["furniture/chair_A", "furniture/chair_A"], -2.6, -0.45, -3.8, -0.45, 180)
	p("restaurant/plate", -2.7, -1.4, 0, 0.755)
	p("restaurant/plate", -3.7, -1.4, 0, 0.755)
	# indoors: all but gone
	home(-10.5, 17.5, 180.0)
	p("city/box_A", 1.6, 1.4, 20, 0.10)
	p("furniture/chair_A", -1.2, -1.4, 210, 0.10)
	p("books", -0.4, 0.6, 40, 0.10)
	p("furniture/cabinet_small", -2.2, 1.6, 270, 0.10)
	# sold: down one side of the driveway, waiting for the pickup
	home(-1.0, 8.0, 180.0)
	says(3, 0.05, 1.3, -10)
	b("clothes_rack", 0.0, -3.7, 90, {"look": 0})
	p("city/box_A", 0.0, 0.2, 8)
	p("city/box_B", 0.05, 0.2, 30, 0.80)
	p("city/box_A", 0.05, -1.2, -12)
	# behind
	home(-8.0, 25.0, 0.0)
	b("swingset", -2.6, 1.0, 90, {"loose": false})
	row(["pool_lounger_white", "pool_lounger_white"], 2.2, -0.6, 3.7, -0.4, 10, 5)
	p("yard_umbrella_yellow", 2.95, -1.3)
	p("sport_volleyball", 0.8, 1.4)
	p("trash_can", 6.6, -2.4)
	p("beach_cooler", 1.0, -1.0, 40)
	p("furniture/armchair", 5.6, 1.5, 320)
	# ...and his tools, which she has put out while he is not looking
	table(4, -4.6, -2.3, 0, [["tool_saw", -0.25, 0.17, 3], ["tool_saw", 0.2, -0.18, 183]])
	row(["tool_sawhorse", "tool_sawhorse"], -6.2, 1.8, -6.2, 3.2, 90, 3)
	row(["tool_box", "tool_paint_white", "tool_paint_white", "tool_paint_red"], -6.7, -1.9, -6.7, 0.2, 90, 10)


func _kids() -> void:
	k.b("townhouse", 9.0, 19.8, 189.0, {"look": 1})
	home(9.0, 19.8, 189.0)   # (across: +x is west)
	says(5, -1.0, 8.4, 4)
	table(6, -2.9, 7.4, 0, [["sandbox_dump_truck", -0.5, 0.0, 90], ["sandbox_dump_truck", 0.45, 0.0, 90]])
	table(0, -5.3, 7.0, 0, [["pool_ducky_yellow", -0.65, 0.0], ["pool_ducky_devil", -0.2, 0.0], ["pool_ducky_angel", 0.25, 0.0], ["sandbox_pail", 0.68, 0.0]])
	row(["sport_bicycle", "sport_bicycle", "sport_tricycle"], 0.9, 7.2, 3.3, 7.2 - 0.3, 80, 4)
	row(["pool_float_pink", "pool_ring_donut", "pool_float_pink", "pool_ring_donut"], -2.0, 5.4, -7.0, 5.2, 0, 15)
	p("plush_raccoon", 4.3, 6.4, 0)
	p("sarge_penguin", 4.3, 5.6, 10)
	for e: Array in [["furniture/couch", 1.6, -2.3, 0, 0.0], ["furniture/table_medium", 0.0, 0.7, 0, 0.0], ["furniture/chair_A", 1.2, 0.8, 270, 0.0], ["sport_beachball", 3.0, 2.5, 0, 0.0], ["furniture/bed_single_A", 1.7, -2.2, 90, 3.3], ["furniture/bed_single_A", -1.5, -2.2, 90, 3.3], ["plush_raccoon", 0.3, 1.0, 180, 3.3],
			["winter_present_box", 3.0, 0.8, 10, 3.3]]:
		p(e[0], e[1], e[2], e[3], 0.10 + e[4])
	# the big back yard round the side: the tree house, the trampoline, the sand
	home(20.0, 19.0, 0.0)
	tree("swing_oak", 25.4, 23.4, 200, 1.0, 1.8)
	b("tree_house", -1.0, 5.2, 60)
	b("trampoline", 6.2, -5.0)
	k.other({"type": "bouncy", "pos": [26.2, LAWN + Pieces.BED - 0.37, 14.0], "rot": [0, 0, 0], "look": 0})
	b("sandbox", -1.8, -5.0, 8)
	p("sandbox_sandcastle", -2.0, -5.3, 20, 0.275)
	p("sandbox_pail", -1.35, -4.6, 0, 0.275)
	b("merry_go_round", 2.2, -1.9, 0, {"pad": 0.1})
	p("sandbox_shovel", -3.9, -5.6, 40)
	p("sport_tricycle", 0.9, -7.0, 120)
	p("pool_ducky_yellow", 4.7, -0.3, 60)
	p("sport_beachball", 7.6, -1.6)
	p("sandbox_dump_truck", 8.4, 2.0, 60)
	p("pool_mattress_blue", 9.0, 4.4, 80)
	# a tea party behind the oak: the guests have been waiting since Thursday
	p("restaurant/table_round_A_small", 7.2, 8.4, 0)
	p("plush_raccoon", 7.2, 7.1, 0)
	p("sarge_penguin", 8.5, 8.6, 270)
	p("furniture/chair_stool", 5.9, 8.5, 0)
	p("furniture/chair_stool", 7.3, 9.7, 0)
	p("restaurant/plate_small", 7.2, 8.0, 0, TEA)
	p("restaurant/plate_small", 7.6, 8.6, 0, TEA)
	p("cupcake_giant", 6.95, 8.65, 0, TEA)
	p("pool_ring_donut", 3.0, 7.9)
	p("winter_sled", 8.6, 6.0, 20)
	p("plush_raccoon", -1.0, 5.2, 0, 2.36)


func _street() -> void:
	k.m("city/car_bus_angel", -27.6, 1.0, 8.0, {"pad": 0.0})
	k.b("sale_banner", -14.0, 1.0, 270.0, {"look": 0, "loose": true})
	for sz: float in [-1.0, 1.0]:
		k.take(-14.0, 1.0 + 4.9 * sz, 0.6, 0.6, 0, "the banner's post")
	k.b("tube_man", C.x, C.y - 1.55, 270.0, {"look": 0, "loose": true, "scale": 1.25})
	k.b("tube_man", C.x, C.y + 1.55, 270.0, {"look": 1, "loose": true, "scale": 1.25})
	k.take(C.x, C.y, 2.0, 5.0, 0, "the tube men")
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		k.b(["flowers_tulips", "flowers_daisies"][i % 2], C.x + cos(a) * 2.25, C.y + sin(a) * 2.25, 40.0 * i, {"loose": true})
	k.m("city/car_pickup", -7.6, -1.1, 270.0, {"pad": 0.05})
	k.m("city/car_hatchback", 10.6, 6.2, 128.0, {"pad": 0.05})
	home(0, 0, 0)
	for e: Array in [["city/firehydrant", -11.7, -3.1], ["lamp_post_1", -19.5, 5.3], ["lamp_post_1", 0.8, 8.0], ["lamp_post_1", -9.4, -3.3], ["lamp_post_1", 14.6, -1.2]]:
		b(e[0], e[1], e[2], 0, {"pad": 0.0})
	for e: Array in [["wheelie_bin", -12.3, -3.4, 0], ["wheelie_bin", -26.6 + 4.6, 5.2, 180], ["city/trash_A", 4.0, 9.3, 180], ["city/bench", -16.6, 5.4, 180], ["city/bench", 14.3, 5.2, 285]]:
		p(e[0], e[1], e[2], e[3])
	# the way in: signs for whoever drives by, a table with coffee for the early ones
	k.b("sale_sign", -24.0, -3.25, 10.0, {"look": 0, "pad": 0.0})
	k.b("sale_sign", -2.3, 5.4, 270.0, {"look": 1, "pad": 0.0})
	for e: Array in [["maple", -12.6, 6.9, 0.75], ["maple", 4.4, -9.4, 0.62], ["park_round", -29.4, 11.4, 0.9], ["park_round", 14.6, 9.4, 0.8], ["park_round", -12.5, -8.6, 0.8], ["birch", -29.4, -11.6, 0.9]]:
		tree(e[0], e[1], e[2], 70.0 * e[1], e[3], 0.7)


func _alley() -> void:
	# back fences and their gates
	for e: Array in [[-30.6, -25.4, -24.9, -25.4, 6], [-23.4, -25.4, -12.4, -25.4, 6], [-12.4, -25.4, -8.0, -25.4, 0], [-6.5, -25.4, 3.6, -25.4, 0], [5.1, -25.4, 8.6, -25.4, 23], [10.1, -25.4, 18.2, -25.4, 23]]:
		fence(e[0], e[1], e[2], e[3], e[4])
	gate(-24.15, -25.4, 0, 1)
	gate(-7.25, -25.4, 0, 0)
	gate(9.35, -25.4, 0, 3)
	# between the back yards
	fence(-12.4, -25.4, -12.4, -21.3, 6)
	fence(5.1, -25.4, 5.1, -19.6, 0)
	fence(18.2, -25.4, 18.2, -19.4, 23)
	home(0, -27.8, 0.0)
	b("dumpster_open", -18.0, -0.7, 0)
	row(["wheelie_bin", "wheelie_bin", "city/trash_A"], -14.6, -1.2, -12.6, -1.2, 0, 8)
	p("trash_bag_pile", -27.8, 0.8, 70)
	p("trash_can", -20.4, 1.4)
	# what nobody wants
	says(4, -2.0, 1.7, 200)
	p("furniture/couch", -4.2, -0.6, 8)
	p("rocking_chair", -1.9, -0.9, 20)
	p("restaurant/fridge_A", 0.34, -1.4, -6)
	p("furniture/chair_A", -5.9, -0.9, 60)
	p("furniture/lamp_standing", -3.0, 0.4, 15)
	p("tool_paint_white", -5.0, 0.6)
	p("trash_bag_pile", 2.6, -0.9, 200)
	p("furniture/armchair", 6.4, -0.8, -12)
	p("wheelie_bin", 11.4, -1.0)
	p("wheelie_bin", 12.3, -1.0, 8)
	p("flower_pot_geraniums", 8.0, -1.0)
	p("trash_can", 15.2, 1.2)
	p("city/box_A", 14.0, -0.9, 20)


func _south() -> void:
	fence(-15.4, 14.0, -15.4, 21.4, 16)
	fence(-15.4, 22.9, -15.4, 29.6, 16)
	gate(-15.4, 22.15, 90, 3)
	fence(0.4, 21.0, 0.4, 25.2, 8)
	fence(0.4, 26.7, 0.4, 29.6, 8)
	gate(0.4, 25.95, 90, 3)
	# behind the kids' house: what is too big to carry round to the front
	home(7.0, 27.0, 0.0)
	b("slide", -3.6, -0.3, 270)
	b("picnic_table", 2.4, 0.4, 5)
	row(["pool_sling_red", "pool_sling_red"], 5.2, 0.6, 6.4, 0.9, 200, 10)
	p("bread_basket", 2.4, 0.4, 20, 0.79)
	p("beach_cooler", 0.6, 1.0, 15)
	p("pool_mattress_blue", 0.2, -1.6, 80)
	p("tiki_torch", 4.2, -0.9)
	p("tiki_torch", 7.4, -0.6)


func _edges() -> void:
	var e := HALF
	k.g("border_houses", 0, -e - 1.6, e * 2.0 + 8.0, 4.0, {"thick": 8.0})
	k.g("border_trees", 0, e + 1.2, e * 2.0 + 8.0, 3.8, {"thick": 7.5, "yaw": 180.0})
	k.g("border_trees", -e - 1.2, 0, e * 2.0 + 4.0, 3.8, {"thick": 7.5, "yaw": 90.0})
	k.g("border_trees", e + 1.2, 0, e * 2.0 + 4.0, 3.8, {"thick": 7.5, "yaw": 270.0})


func _go() -> void:
	noise.seed = 25
	k = load("res://tools/new_maps/kit.gd").new("Everything Must Go", HALF, 1225, {"time": "day", "weather": "clear", "backdrop": "hills", "sky": "gold_morning",
			"ground_color": "#6f8a45", "wall_color": "#6f8a45"})
	garages = [[Vector2(-16.0, -14.0), 0.0], [Vector2(1.2, -14.2), 0.0], [Vector2(-3.6, 17.2), 180.0]]
	k.floors = high
	_ground()
	_edges()
	k.starts(Vector2(-22.6, 1.0), Vector2(23.0, -17.2))
	_street()
	_adventurer()
	_band()
	_baker()
	_demon()
	_collector()
	_living_room()
	_kids()
	_alley()
	_south()
	for g: Array in garages:
		k.light(g[0].x, 3.0, g[0].y, "#ffe2b0", 7.0, 0.9)
	k.shrine(0.0, 1.0, 0.02)   # (in the middle of the road, where it opens out into the circle)
	k.finished = true
	k.save("everything_must_go")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()
