# Restless Acre (Dec 23 2026): a walled graveyard on an autumn night in fog, 64 m across. A built-in map: change this, not maps/restless_acre.json.
#   godot --headless --path . -s res://tools/new_maps/restless_acre.gd -- --ship
# South: the gate (angels start inside it). South-west the chapel and its churchyard, south-east the pumpkin patch. Across the middle two
# burial plots in iron fences, the blessed to the west, the damned to the east, a great oak between them. North-west the hedge maze, north-east
# the Crooked Crypt (demons start between). Its light is the mood "harvest_moon" (map_moods.gd). Hedges count as solid (reach.gd checks the ways).
# The land is a flat "meadow" terrain, not the plain floor: only terrain can have an open grave dug into it (ground_mix.gd HOLES).
extends SceneTree

const Terrain = preload("res://scripts/terrain.gd")
const HEIGHTS = preload("res://scripts/acre_heights_shapes.gd")
const HALF := 32.0
const EDGE := HALF + 0.5      # where everybody is stopped (map_edge.gd FACE)
const FACE := EDGE - 0.02     # the wall's inside face: a hair before it, so the edge's shimmer stays behind the stones
const WALL := 0.7             # how thick it is
const FENCE := 3.0            # a fence panel's length
const WARM := "#ffb45e"
const STRAW := "#ffb878"        # (the long grass has dried off)
var k
var trees := []               # where the leafy ones stand (straw grows round their feet)


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Restless Acre", HALF, 1031, {"time": "night", "weather": "fog", "backdrop": "hills",
			"ground_color": "#5a4a2e", "wall_color": "#5c5b5e", "mood": "harvest_moon", "terrain": Terrain.flat("autumn", HALF)})
	k.starts(Vector2(0, 26.5), Vector2(-5.2, -27))
	_walls()
	_outside()
	_paths()
	_chapel()
	_plot(-27.0, -6.0, 1)
	_plot(6.0, -6.0, 2)
	_oak()
	_maze(-28.5, -28.4)
	_crypt()
	_pumpkins()
	_lamps()
	_small_things()
	_trees()
	_lawn()
	k.shrine(3.4, -3.0, 0.03)   # (by the oak, between the blessed and the damned)
	_heights()
	k.finished = true
	k.save("restless_acre")
	quit()


# ---------------------------------------------------------------- helpers

# A straight ground run (hedge, wall, edging) from one point to another; `cut` m left off at both ends.
func _line(kind: String, x0: float, z0: float, x1: float, z1: float, high: float, thick: float, what := "") -> void:
	var a := Vector2(x0, z0)
	var b := Vector2(x1, z1)
	var yaw := rad_to_deg(atan2(-(b.y - a.y), b.x - a.x))
	var c := (a + b) * 0.5
	k.g(kind, c.x, c.y, a.distance_to(b), thick, {"thick": high, "yaw": yaw})
	if what != "":
		k.take(c.x, c.y, a.distance_to(b), thick, yaw, what)


# Fence panels end to end; `out` are the panels left out (the ways through), `bad` the broken ones.
func _fence(x0: float, z0: float, dx: float, dz: float, n: int, out: Array, bad: Array) -> void:
	var yaw := rad_to_deg(atan2(-dz, dx))
	for i in n:
		var x := x0 + dx * FENCE * (i + 0.5)
		var z := z0 + dz * FENCE * (i + 0.5)
		if i in out:
			continue
		k.m("halloween/fence_broken" if i in bad else "halloween/fence", x, z, yaw, {"loose": true})
		k.take(x, z, FENCE, 0.4, yaw, "fence")


# A round (or ring-shaped) patch of ground, cut from squares and smoothed.
func _disc(kind: String, x: float, z: float, r: float, inner: float, y: float, more := {}) -> void:
	var cell := 0.5
	var n := int(ceilf(r / cell)) * 2 + 2
	var rows := PackedStringArray()
	for j in n:
		var s := ""
		for i in n:
			var d := Vector2((i + 0.5 - n * 0.5) * cell, (j + 0.5 - n * 0.5) * cell).length()
			s += "1" if d <= r and d >= inner else "0"
		rows.append(s)
	var m := {"y": y, "cells": "/".join(rows), "cell": cell, "smooth": 0.8}
	m.merge(more, true)
	k.g(kind, x, z, n * cell, n * cell, m)


func _lamp(x: float, z: float, yaw := 0.0) -> void:
	k.m("halloween/post_lantern_base", x, z, yaw, {"pad": 0.2})
	k.light(x, 2.2, z, WARM, 10.0, 3.0)


# A leafy tree in its autumn colors: look 2 mixed, 4 gold, 5 orange, 6 red.
func _tree(kind: String, x: float, z: float, look: int, scale := 1.0) -> void:
	k.b(kind, x, z, k.rng.randf() * 360.0, {"look": look, "scale": scale, "loose": true})
	k.take(x, z, 1.1, 1.1, 0.0, "tree")
	trees.append(Vector2(x, z))


# ---------------------------------------------------------------- the pieces

# The wall's inside face is the map's edge itself, all the way round (Ted, Dec 25: a strip 0.65 m wide was left behind it, and one could walk in
# there). Its flat side faces in: on the side with the buttresses its solid stands 0.2 m in front of the stones. The gate's leaves are on the line too.
func _walls() -> void:
	var out := FACE + WALL       # its outside face
	var e := FACE + WALL * 0.5   # its middle
	_line("border_wall", out, -e, -out, -e, 3.0, WALL)
	_line("border_wall", -e, -FACE, -e, FACE, 3.0, WALL)
	_line("border_wall", e, FACE, e, -FACE, 3.0, WALL)
	_line("border_wall", -out, e, -1.5, e, 3.0, WALL)   # (its ends run into the gate's posts: no slit between them)
	_line("border_wall", 1.5, e, out, e, 3.0, WALL)
	k.m("halloween/arch_gate", 0, EDGE, 180, {"loose": true, "size": [1.05, 1.05, 1.05]})


# What is seen over the wall: woods on three sides, rough grass under them, the lane going on past the gate.
func _outside() -> void:
	for t: Array in [[-HALF - 6.0, -36.6, HALF + 6.0, -36.6], [-36.6, -33.0, -36.6, 30.0], [36.6, -33.0, 36.6, 14.0]]:
		_line("border_trees", t[0], t[1], t[2], t[3], 8.5, 2.3)   # (thin enough for one row of trees: only their tops show over the wall)
	k.g("crazy", 0, 39.25, 3.2, 13.5, {"y": -0.06, "wear": 2})


# Straw left standing where nobody mows: along the walls, round the trees' feet, behind the stones.
func _lawn() -> void:
	k.g("grave_earth", 18, -20.4, 17, 14.5, {"y": -0.08, "thick": 0.1, "edge": 1.2, "smooth": 1.5})
	var at := []
	for i in 22:
		var s := -29.4 + 2.8 * i
		at.append_array([[s, 31.5], [s, -31.5], [-31.5, s], [31.5, s]])
	for t: Vector2 in trees:
		for a in 2:
			at.append([t.x + k.rng.randf_range(-1.1, 1.1), t.y + k.rng.randf_range(-1.1, 1.1)])
	for x: float in [-26.0, -20.0, -14.0, -8.0, 8.0, 14.0, 20.0, 26.0]:
		at.append_array([[x + k.rng.randf_range(-1.0, 1.0), -5.5], [x + k.rng.randf_range(-1.0, 1.0), 8.4]])
	for q: Array in at:
		var x: float = q[0] + k.rng.randf_range(-0.7, 0.7)
		var z: float = q[1] + k.rng.randf_range(-0.25, 0.25)
		if _paved(x, z) or k.rng.randf() < 0.22:
			continue
		if q[1] < -11.0 and x > -30.0 and x < -10.6 and q[1] > -29.4:   # (the maze keeps its bare earth)
			continue
		k.b("dry_grass", x, z, k.rng.randf() * 360.0, {"loose": true, "look": 1 if k.rng.randf() < 0.3 else 0, "size": [k.rng.randf_range(0.7, 1.25), k.rng.randf_range(0.8, 1.0), k.rng.randf_range(0.6, 1.0)]})


# On a path, in the pumpkin patch, the chapel, the crypt or where somebody starts?
func _paved(x: float, z: float) -> bool:
	for r: Array in [[0, 19.0, 4.4, 26], [0, -17.3, 4.4, 23], [-6.6, 20, 12, 3.6], [0, 12.2, 60, 3.4], [0, -8.9, 60, 3.4], [29.2, 1.6, 3.2, 21], [-29.2, 1.6, 3.2, 21],
			[18.2, 21.6, 19, 13.4], [-20.8, 20, 18.6, 10.4], [18, -20.4, 11.4, 14], [0, 26.5, 6, 6], [-5.2, -27, 5, 5]]:
		if absf(x - r[0]) < r[2] * 0.5 and absf(z - r[1]) < r[3] * 0.5:
			return true
	return Vector2(x, z - 1.5).length() < 7.0


func _paths() -> void:
	var P := {"edge": 0.5, "smooth": 0.6}
	var crazy := {"y": -0.075, "wear": 1, "color": "#a9a59c", "edge": 0.3, "smooth": 0.3}   # (sunk into the grass, its rim broken: not a slab laid on top)
	k.g("crazy", 0, 19.75, 3.2, 25.5, crazy)                         # the gate to the oak
	k.g("crazy", 0, -17.3, 3.2, 21.0, crazy)                         # the oak to the north wall
	_disc("crazy", 0, 1.5, 6.2, 3.2, -0.068, {"edge": 0.3, "wear": 1, "color": "#a9a59c"})               # round the oak
	k.g("crazy", -6.6, 20, 10.4, 2.4, crazy.merged({"y": -0.082}, true))      # to the chapel's door
	for r: Array in [[0, 12.2, 58, 2.3], [0, -8.9, 58, 2.3], [29.2, 1.6, 2.2, 21], [-29.2, 1.6, 2.2, 21], [18, -11.0, 2.6, 3.4]]:
		k.g("gravel", r[0], r[1], r[2], r[3], P.merged({"y": -0.056}))


func _chapel() -> void:
	k.b("chapel", -20.5, 20, 90, {"look": 0})
	k.b("wayside_shrine", -10.8, 23.2, 90, {"look": 0})
	k.light(-20.5, 3.2, 20, "#ffc777", 10.0, 1.8)      # candlelight inside, through the glass
	k.light(-12.0, 2.6, 20, WARM, 8.0, 1.6)            # over the door
	# the old churchyard behind and beside it
	for s: Array in [["halloween/gravestone", -26.5, 27.6], ["acre_cross", -23.3, 27.9], ["halloween/gravemarker_A", -20.4, 27.4], ["acre_tablet_halo", -14.6, 27.8],
			["halloween/grave_A_destroyed", -11.2, 27.7]]:
		k.prop(s[0], s[1], s[2], fposmod(k.rng.randf_range(-6, 6), 360.0))
	k.b("table_tomb", -17.6, 28.0, 90, {"look": 0})
	k.m("halloween/tree_dead_large", -29.2, 14.6, 120)


# A burial plot in iron railings, 21 x 15 m, its corner at (x, z): three rows of six graves, some fresh, two of them open.
func _plot(x: float, z: float, which: int) -> void:
	var one := which == 1
	_fence(x, z, 1, 0, 7, [1, 4] if one else [2, 5], [3] if one else [])            # north
	_fence(x, z + 15, 1, 0, 7, [2, 5] if one else [1, 4], [] if one else [6])       # south
	_fence(x, z, 0, 1, 5, [3] if one else [2], [0] if one else [4])                 # west
	_fence(x + 21, z, 0, 1, 5, [2] if one else [1], [] if one else [3])             # east
	for c: Array in [[x, z], [x + 21, z], [x, z + 15], [x + 21, z + 15]]:
		k.m("halloween/fence_pillar", c[0], c[1], 0, {"loose": true, "size": [1.25, 1.1, 1.25]})
	var stones := ["acre_cross", "halloween/gravestone", "acre_tablet_halo", "halloween/grave_B", "acre_urn", "halloween/gravemarker_A", "acre_tablet_halo", "halloween/gravestone"] if one \
			else ["acre_tablet_horns", "halloween/grave_A", "acre_obelisk", "halloween/gravestone", "acre_tablet_horns", "halloween/grave_A_destroyed", "acre_obelisk", "halloween/gravemarker_B"]
	var open := [[1, 4], [2, 1]] if one else [[0, 4], [1, 1], [2, 3]]        # [row, place]
	var gone := [[0, 0], [2, 5], [1, 2], [1, 3]]                             # left bare: a way in, a bench, the statue's place
	k.b("mourning_angel", x + 10.5, z + 7.4, 0, {"look": 0 if one else 1, "pad": 0.5})
	var fresh := [[0, 2], [0, 4], [1, 0], [1, 5], [2, 3], [2, 4]] if one else [[0, 2], [1, 3], [1, 5], [2, 0], [2, 1]]
	for row in 3:
		for i in 6:
			if [row, i] in gone:
				continue
			var gx: float = x + 2.35 + 3.26 * i + k.rng.randf_range(-0.15, 0.15)
			var gz := z + 1.5 + 4.9 * row
			var dug: bool = [row, i] in open
			k.prop(stones[(row * 5 + i * 3 + which) % stones.size()], gx, gz - (0.35 if dug else 0.0), fposmod(k.rng.randf_range(-7, 7), 360.0))
			if dug:
				k.m("halloween/floor_dirt_grave", gx, gz + 1.75, 0, {"y": -1.13, "loose": true})
				_heaped(gx, gz + 1.75)
				k.take(gx, gz + 1.75, 3.0, 3.0, 0.0, "open grave")
			elif [row, i] in fresh:
				k.g("grave_mound", gx, gz + 1.45, 1.05, 2.1, {"thick": 0.34, "yaw": k.rng.randf_range(-4, 4)})
				k.take(gx, gz + 1.45, 1.1, 2.1, 0.0, "grave")
	k.m("halloween/tree_dead_large", x + 1.6, z + 1.6, k.rng.randf() * 360.0, {"scale": 1.25, "pad": 0.1})
	_tree("maple" if one else "oak", x + 19.0, z + 12.9, 5 if one else 2, 0.8)


# The earth thrown out round an open grave: it hides the square slab the hole is cut in.
func _heaped(x: float, z: float) -> void:
	var rows := PackedStringArray()
	for j in 14:
		var s := ""
		for i in 13:
			s += "0" if absf((i - 6) * 0.3) < 0.8 and absf((j - 6.5) * 0.3) < 1.3 else "1"
		rows.append(s)
	k.g("grave_earth", x, z, 3.9, 4.2, {"y": -0.07, "cells": "/".join(rows), "cell": 0.3, "edge": 0.4, "smooth": 0.5})


func _oak() -> void:
	k.b("swing_oak", 0, 1.5, 25, {"look": 5, "loose": true})
	k.take(0, 1.5, 2.6, 2.6, 0.0, "the oak")
	_disc("grave_earth", 0, 1.5, 3.4, 0.0, -0.06)
	for a in [20.0, 140.0, 260.0]:
		var v := Vector2.from_angle(deg_to_rad(a)) * 4.7
		k.prop("halloween/bench", v.x, 1.5 + v.y, fposmod(90.0 - a + 180.0, 360.0))


# Five by five squares of 3.4 m between tall hedges, its corner at (x, z). Five ways in, and every square has two ways out: no dead ends, no
# square that cuts off another (hedges are as solid as trees).
func _maze(x: float, z: float) -> void:
	var c := 3.4
	k.g("grave_earth", x + c * 2.5, z + c * 2.5, c * 5 + 1.0, c * 5 + 1.0, {"y": -0.08, "edge": 0.6, "smooth": 0.6})
	# along x: [line, from, to]; along z: [line, from, to] (in squares)
	var ew := [[0, 0, 5], [2, 1, 5], [3, 0, 1], [3, 3, 5], [4, 1, 3], [5, 0, 1], [5, 3, 5]]
	var ns := [[0, 0, 5], [1, 1, 2], [2, 0, 1], [2, 2, 5], [3, 1, 2], [4, 0, 1], [4, 3, 4], [5, 1, 2], [5, 4, 5]]
	for w: Array in ew:
		_line("hedge_tall_autumn", x + c * w[1] - 0.45, z + c * w[0], x + c * w[2] + 0.45, z + c * w[0], 2.3, 0.9, "hedge")
	for w: Array in ns:
		_line("hedge_tall_autumn", x + c * w[0], z + c * w[1] + 0.4, x + c * w[0], z + c * w[2] - 0.4, 2.28, 0.86, "hedge")
	k.prop("halloween/shrine_candles", x + c * 2.75, z + c * 2.5, 90)
	k.light(x + c * 2.6, 1.7, z + c * 2.5, "#ff8a4a", 7.0, 1.6)
	for q: Array in [["halloween/skull_candle", 0.5, 0.55], ["halloween/lantern_standing_gothic", 4.5, 0.6], ["halloween/pumpkin_orange_small", 0.4, 3.6],
			["halloween/bench", 4.5, 2.5], ["halloween/gravemarker_B", 1.5, 1.6], ["halloween/ribcage", 3.5, 3.5], ["halloween/lantern_standing", 1.5, 4.5],
			["halloween/pumpkin_yellow", 3.4, 4.55], ["halloween/skull", 2.5, 0.5]]:
		k.prop(q[0], x + c * q[1], z + c * q[2], -1.0, 0.0, {"state": 1} if "lantern" in q[0] or "candle" in q[0] else {})


func _crypt() -> void:
	k.b("crooked_crypt", 18, -20.6, 0, {"look": 0})
	k.b("wayside_shrine", 9.6, -13.2, 0, {"look": 2})
	k.light(18, 4.6, -20.5, "#ff6a35", 8.0, 1.8)        # an ember glow out of its door
	k.b("table_tomb", 7.6, -21.4, 60, {"look": 1})
	k.b("table_tomb", 27.2, -18.0, 100, {"look": 1})
	for t: Array in [[9.4, -28.4, "large", 200], [28.8, -14.6, "medium", 80]]:
		k.m("halloween/tree_dead_%s" % t[2], t[0], t[1], t[3], {"scale": 1.3})
	k.b("evil_tree_med", 6.6, -26.6, 40, {"look": 0, "loose": true})
	k.take(6.6, -26.6, 1.4, 1.4, 0.0, "tree")
	# coffins waiting outside, one row by the wall
	for c: Array in [["halloween/coffin", 25.6, -21.0, 90], ["halloween/coffin_decorated", 25.6, -24.0, 80], ["halloween/coffin", 10.6, -20.0, 12],
			["halloween/coffin_decorated", 8.0, -17.2, 100], ["halloween/coffin", 26.4, -12.2, 100]]:
		k.prop(c[0], c[1], c[2], c[3])
		k.take(c[1], c[2], 2.4, 2.4, 0.0, "coffin")
	k.b("hell_brazier", 14.3, -11.9, 0, {"pad": 0.1})
	k.b("hell_brazier", 21.7, -11.9, 0, {"pad": 0.1})


func _pumpkins() -> void:
	k.g("dirt", 18.2, 21.6, 18.0, 12.4, {"y": -0.08, "edge": 0.8, "smooth": 1.0})
	for r in 5:   # the rows, heaped up
		k.g("grave_earth", 18.2, 16.8 + 2.4 * r, 15.6, 1.0, {"y": -0.02, "thick": 0.13, "edge": 0.4, "smooth": 0.4})
	for s: Array in [[8.6, 15.4, 8.6, 18.4], [8.6, 21.2, 8.6, 27.6], [10.4, 15.0, 16.4, 15.0], [19.6, 15.0, 27.6, 15.0]]:
		_line("edge_fence", s[0], s[1], s[2], s[3], 0.6, 0.12, "picket fence")
	k.b("outhouse", 28.6, 28.4, 225, {"look": 0})
	k.prop("med_scarecrow", 18.2, 20.4, 330)
	k.light(18.2, 2.8, 22.6, WARM, 11.0, 1.8)
	var kinds := ["pumpkin", "halloween/pumpkin_orange", "halloween/pumpkin_orange_small", "pumpkin", "halloween/pumpkin_yellow", "halloween/pumpkin_orange", "halloween/pumpkin_yellow_small"]
	var n := 0
	for r in 5:
		for i in 7:
			var px: float = 11.4 + 2.2 * i + k.rng.randf_range(-0.5, 0.5)
			var pz: float = 16.8 + 2.4 * r + k.rng.randf_range(-0.15, 0.15)
			if k.room_at(px, pz) < 0.45 or k.rng.randf() < 0.16:
				if k.room_at(px, pz) >= 0.45:
					k.b("fern", px, pz, 0, {"scale": 0.8, "loose": true})
				continue
			k.prop(kinds[n % kinds.size()], px, pz, -1.0, 0.1)
			n += 1
	for j: Array in [["halloween/pumpkin_orange_jackolantern", 9.8, 16.2, 215], ["halloween/pumpkin_yellow_jackolantern", 9.9, 26.6, 300], ["jack_o_lantern_grin", 7.4, 19.4, 270],
			["jack_o_lantern_scary", 7.5, 20.7, 255], ["jack_o_lantern_goofy", 17.4, 14.0, 180], ["halloween/pumpkin_orange_jackolantern", 26.6, 16.4, 200]]:
		k.prop(j[0], j[1], j[2], j[3], 0.0, {"state": 1})
	k.prop("hay", 27.4, 20.2, 80)
	k.prop("hay", 27.2, 21.8, 100)
	k.prop("hay", 25.4, 28.4, 10)
	k.m("medieval/wheelbarrow", 24.6, 13.2, 70, {"loose": true, "scale": 0.7})
	k.take(24.6, 13.2, 2.2, 1.4, 0, "wheelbarrow")


func _lamps() -> void:
	for l: Array in [[-3.6, 27.6, 90], [2.5, 22.6, 270], [-2.5, 16.4, 90], [2.5, 10.4, 270], [-2.5, -5.6, 90], [2.5, -11.6, 270], [-2.5, -17.8, 90], [2.5, -24.2, 270],
			[-10.8, 17.8, 0], [-28.0, 10.9, 0], [28.0, 10.9, 0], [-16.5, 11.0, 0], [16.4, 11.0, 0], [-10.0, -10.6, 0], [27.9, -7.4, 0], [12.4, -10.6, 0], [-28.0, -7.4, 0]]:
		_lamp(l[0], l[1], l[2])


# Lanterns, skulls, candles, tools: what else there is to be.
func _small_things() -> void:
	for p: Array in [["med_lectern", -11.6, 17.4, 90], ["halloween/bench", -12.0, 25.6, 0], ["crate", -28.6, 20.4, 10], ["barrel", -28.7, 21.8, 0], ["med_candles", -11.8, 22.0, 90],
			["halloween/shrine", 4.2, 27.6, 200], ["halloween/bench", 4.0, 16.2, 270], ["halloween/bench", -4.0, -13.4, 90]]:
		k.prop(p[0], p[1], p[2], p[3])
	var lit := {"state": 1}
	for p: Array in [["halloween/lantern_standing_victorian", -13.6, 5.2], ["halloween/lantern_standing_gothic", -20.4, 0.2], ["halloween/lantern_standing", 13.6, 5.4], ["halloween/lantern_standing_carriage", 20.2, 0.4],
			["halloween/lantern_standing_gothic", 23.2, 6.0], ["halloween/skull_candle", 14.2, -12.9], ["halloween/skull_candle", 21.8, -12.9], ["halloween/lantern_standing_victorian", 4.4, -9.8]]:
		if k.room_at(p[1], p[2]) > 0.3:
			k.prop(p[0], p[1], p[2], -1.0, 0.0, lit)
	for p: Array in [[2.4, 14.2], [-2.4, 8.9], [2.3, -6.2], [-2.4, -14.6], [2.4, -21.0], [-9.4, 18.2], [-15.0, 13.9], [15.0, 13.8], [22.4, -10.4], [-21.4, -10.3]]:
		k.prop("acre_lamp", p[0], p[1], -1.0, 0.0, lit)
	for p: Array in [[7.4, 27.6], [-9.0, 14.4], [-8.9, -11.0], [25.6, 14.0], [-25.4, 25.6], [12.2, -27.6]]:
		k.prop("acre_leaf_heap", p[0], p[1])
	for p: Array in [[10.0, 19.6], [26.6, 24.6], [22.0, 14.2], [-10.6, 15.0]]:
		k.prop("acre_basket", p[0], p[1])
	k.prop("acre_urn", -9.4, 25.6, 90)
	k.prop("acre_obelisk", 12.4, -14.6, 0)
	k.around(["tool_spade", "med_bucket", "halloween/skull"], -14.5, 2.0, 1.0, 5.0)
	k.around(["tool_spade_medieval", "med_handcart", "halloween/skull"], 14.5, 2.0, 1.0, 6.0)
	k.around(["halloween/skull", "halloween/ribcage", "halloween/skull", "halloween/candle_triple"], 10.5, -22, 1.5, 6.0)
	k.around(["halloween/pumpkin_orange", "crate", "halloween/lantern_standing"], -7.6, 15.9, 0.3, 2.2)
	k.around(["halloween/gravestone", "halloween/skull"], -5.0, -20.0, 0.5, 4.5)
	for f: Array in [[-14.6, 4.9], [13.3, 4.4], [22.6, 4.4], [-22.8, 3.4], [7, -20], [24, -13]]:
		k.b("evil_fingers", f[0], f[1], 0, {"loose": true, "scale": 1.2})
	k.fx("haunting", 16.5, 0.4, 2.0, {"amount": 0.5, "scale": 0.75})
	k.fx("ghosts", -14.8, 0.1, 1.6, {"amount": 0.7})
	# (eyes in the hedge straight ahead of whoever comes in by the east; Dec 26: they stood in the gateway itself, in the air)
	k.fx("demon_eyes", -14.37, 1.0, -26.7, {"rot": [0.0, 90.0, 0.0], "flat": true})


# Orange over the way in, gold over the churchyard, red toward the crypt; leaves come down under some of them.
func _trees() -> void:
	for t: Array in [["oak", 5.4, 25.4, 5, 1.05], ["maple", -5.8, 24.6, 4, 1.05], ["oak", -4.9, 14.7, 5, 0.95], ["maple", 5.2, 18.4, 5, 1.0], ["birch", -28.9, 28.7, 4, 0.9],
			["oak", -7.2, -13.6, 5, 1.0], ["maple", -8.2, -21.4, 6, 0.95], ["maple", 5.6, -14.8, 2, 1.0], ["birch", 28.9, -9.9, 4, 0.9], ["oak", 28.4, -26.6, 2, 0.9], ["birch", -29.6, -9.9, 4, 0.85]]:
		if k.room_at(t[1], t[2]) < 0.35:
			k.said.append("a tree at %.1f, %.1f stands in something" % [t[1], t[2]])
		_tree(t[0], t[1], t[2], t[3], t[4])
	k.b("leaf_fall", 0, 1.5, 0, {"loose": true, "size": [1.5, 1.0, 1.4]})
	k.b("leaf_fall", 1.0, 22.0, 30, {"loose": true, "size": [1.3, 0.9, 1.0]})
	k.b("leaf_fall", -7.4, -17.0, 0, {"loose": true, "look": 1, "size": [0.8, 0.9, 1.2]})
	for l: Array in [[2.2, 3.4, 4.6], [-2.6, 3.4, -0.6]]:   # (from below into the great oak's crown)
		k.light(l[0], l[1], l[2], "#ffa24a", 8.0, 2.6)


# ---------------------------------------------------------------- up and down (Ted, Jan 1 2027; acre_heights.gd)

# All of it comes after what was there before, and throws no dice: every older piece stays where Ted knows it. What was in the way is moved by name.
func _heights() -> void:
	_shift("table_tomb", 7.6, -21.4, 8.9, -22.6)
	_shift("acre_lamp", 2.4, -21.0, 2.2, -23.0)
	_shift("halloween/skull", 6.01, -19.02, 7.7, -18.3)
	_shift("evil_fingers", 7.0, -20.0, 7.9, -19.3)
	k.b("acre_bell_tower", 4.4, -19.9, -90, {"loose": true})
	# across to the crypt's roof, 6.6 m up; a ladder from its terrace is the second way up, the coffins' chute the quick way down
	k.b("acre_rope_bridge", 10.475, -19.9, 0, {"y": 5.95, "loose": true})
	k.b("acre_staging", 15.6, -20.275, 0, {"y": 2.65, "loose": true})
	k.m("medieval/ladder_lean", 14.7, -22.02, 180, {"y": 2.65, "size": [1.0, 1.317, 1.0], "loose": true})
	k.b("acre_coffin_chute", 15.1, -18.95 + HEIGHTS.c_long() * 0.5, 0, {"loose": true})
	_catacomb()


# Under the great oak, from one open grave to the other: those two become its stairs.
func _catacomb() -> void:
	for x: float in [-11.758, 11.678]:
		k.pieces.erase(_the("halloween/floor_dirt_grave", x, 2.15))
		k.pieces.erase(_the("ground", x, 2.15))
	k.b("acre_catacomb", 0, 2.15, 0, {"loose": true})
	# the earth thrown out round either stair
	for s: float in [-1.0, 1.0]:
		var rows := PackedStringArray()
		for j in 18:
			var row := ""
			for i in 26:
				var at := Vector2((i - 12.5) * 0.25, (j - 8.5) * 0.25)
				row += "0" if absf(at.x) < 1.75 and absf(at.y) < 1.05 or (at.x * s > 1.7 and absf(at.y) < 1.05 and at.x * s < 2.3) else "1"
			rows.append(row)
		k.g("grave_earth", s * 11.1, 2.15, 6.5, 4.5, {"y": -0.07, "cells": "/".join(rows), "cell": 0.25, "edge": 0.4, "smooth": 0.5})
	# candles in the walls down there
	for e: Array in [[0.0, -0.35, 0, -1.6], [0.0, 4.65, 180, -1.6], [-5.95, 3.05, 180, -1.85], [5.95, 1.25, 0, -1.85]]:
		k.b("uc_niche", e[0], e[1], e[2], {"y": e[3], "loose": true})
	_up_and_down_things()


# What lies about up there and down there, to hide as (the rest of it is locked: k.finished).
func _up_and_down_things() -> void:
	const LIT := {"state": 1}
	# under the tower's stair, and by the bell
	k.prop("barrel", 5.9, -21.4, 20)
	k.prop("crate", 5.9, -19.6, 84)
	k.prop("med_bucket", 4.75, -21.5, 130)
	k.prop("halloween/lantern_standing", 3.9, -21.55, 40, 0.0, LIT)
	k.prop("crate", 2.95, -21.4, 4, 6.6)
	k.prop("halloween/lantern_standing_gothic", 6.1, -21.6, 200, 6.6, LIT)
	# on the deck; and the coffin that missed the cart
	k.prop("barrel", 16.2, -21.05, 75, 6.6)
	k.prop("crate", 16.25, -19.6, 12, 6.6)
	k.prop("halloween/lantern_standing", 15.5, -21.3, 310, 6.6, LIT)
	k.prop("halloween/coffin", 13.3, -16.7, 8)
	# down below: the shelves' skulls, what stands in the niches
	const DEEP := -2.6
	for e: Array in [[3.36, 3.85, 0, 262], [3.36, 0.5, 1, 280], [3.34, 3.7, 1, 275], [-3.36, 0.4, 0, 95], [-3.36, 3.9, 1, 80], [-3.34, 0.55, 1, 100]]:
		k.prop("halloween/skull", e[0], e[1], e[3], [-2.15, -1.2][e[2]])
	k.prop("halloween/bone_C", 3.3, 0.45, 97, -2.15)
	k.prop("halloween/bone_C", -3.3, 3.8, 82, -2.15)
	k.prop("halloween/coffin_decorated", 0.0, 3.8, 90, DEEP)
	k.prop("crate", -4.7, 3.42, 3, DEEP)
	k.prop("barrel", 1.6, 5.02, 30, DEEP)
	k.prop("acre_urn", 7.2, 0.9, 0, DEEP)
	k.prop("acre_urn", -2.6, 0.1, 30, DEEP)
	k.prop("halloween/ribcage", -7.2, 3.4, 175, DEEP)
	k.prop("halloween/skull", -1.6, -0.7, 10, DEEP)
	k.prop("halloween/candle_triple", 4.7, 0.85, 20, DEEP, LIT)
	k.prop("halloween/skull_candle", 2.5, 4.2, 215, DEEP, LIT)
	k.prop("halloween/candle_melted", -4.5, 0.8, 0, DEEP, LIT)
	k.prop("halloween/skull", -4.95, 0.9, 20, DEEP)
	k.prop("halloween/lantern_standing", 8.9, 1.55, 300, DEEP, LIT)
	k.prop("halloween/lantern_standing", -8.9, 2.75, 120, DEEP, LIT)


# The one piece of this kind that stands there goes somewhere else.
func _shift(what: String, x: float, z: float, x1: float, z1: float) -> void:
	var p := _the(what, x, z)
	if not p.is_empty():
		p["pos"] = [x1, p["pos"][1], z1]


func _the(what: String, x: float, z: float) -> Dictionary:
	for p: Dictionary in k.pieces:
		if what in [str(p.get("kind", "")), str(p.get("prop", "")), str(p.get("model", "")), p["type"]] and Vector2(p["pos"][0] - x, p["pos"][2] - z).length() < 0.06:
			return p
	k.said.append("no %s at %.2f, %.2f" % [what, x, z])
	return {}
