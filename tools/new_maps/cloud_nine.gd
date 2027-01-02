# Cloud Nine (Dec 23 2026): a round garden island in the morning sky. From the Pearly Gates the eye goes straight up: a winged fountain, a
# ring of marble round a flower garden, a pool, and water falling down three marble terraces from the golden-domed rotunda. The Tree of
# Life on a lawn of its own beside that view, never in it; a cloister, a cafe, a cloud villa, the winged tower, a waterfall at the brink.
#   godot --headless --path . -s res://tools/new_maps/cloud_nine.gd            (to tools/previews; -- --ship writes the game's map)
# A place is a bearing from the middle (0 = north, 90 = east) and metres out. Every number is a first guess.
extends SceneTree

const HALF := 36.0
const R := 35.4                 # the round edge
const LV := 1.5                 # one terrace's rise
# terraces: [how far out the front is, half its width in degrees, how far north its straight middle stands (the cascade's back)]
const TERR := [[13.0, 52.0, 12.5], [17.6, 40.0, 17.0], [22.2, 28.0, 22.0]]
const MID := 4.0                # half the straight middle of every front
const LAWN := 0.06              # the lawn's top at the foot of the terraces
const CLOISTER := Vector2(-20.4, 3.4)
const CAFE := Vector2(20.5, -4.5)
const TREE := Vector2(-12.0, 18.0)        # the Tree of Life
const WARM := "#fff1d8"         # what the marble underfoot is tinted: morning sun
const WALK_IN := [Rect2(-33.0, -5.0, 23.2, 16.8), Rect2(15.8, -8.8, 9.4, 8.6)]   # (their floors are their own)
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


# How high the floor really is there: paving and lawns lie on the terraces, and what stands on them must not sink in.
func floor_y(x: float, z: float) -> float:
	var n := level(x, z)
	if n > 0:
		return n * LV + (0.05 if _lawn(n - 1, x, z) else 0.0)
	for b: Rect2 in WALK_IN:
		if b.has_point(Vector2(x, z)):
			return LAWN
	return 0.12 if _way(x, z, 0.0) else 0.09 if _way(x, z, 0.4) else LAWN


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
	_set_ways()
	k.floors = floor_y
	k.stand("cafe", "halo_cafe", 1, CAFE.x, CAFE.y, -90, self)
	k.stand("chapter room", "cloister", 0, CLOISTER.x, CLOISTER.y, 90, self)
	for i in 4:
		await physics_frame
	grounds()
	terraces()
	buildings()
	edge()
	garden()
	heaps()
	things()
	k.starts(Vector2(0, 30.8), pol(62, 28.4))
	k.shrine(6.4, 3.4, 0.12)   # (on the paving by the flower garden, beside the view from the gates and never in it)
	k.finished = true
	k.save("cloud_nine")
	quit()


var ways := []                  # paved ways: [from, to, half the width]

func _set_ways() -> void:
	ways = []
	for s: float in [-1.0, 1.0]:
		ways.append([pol(35.3 * s, 8.0), pol(35.3 * s, 11.6), 2.1])                  # the ring to the first terrace's steps
		ways.append([Vector2(18.2 * s, -10.6), pol(62 * s, 31.0), 1.5])               # its side steps to the brink
	ways.append([Vector2(12.0, -8.0), Vector2(18.2, -10.8), 1.5])
	ways.append([Vector2(-7.0, -6.0), Vector2(-18.2, -9.6), 1.3])
	ways.append([Vector2(-18.2, -9.6), Vector2(-32.4, -8.6), 1.0])
	ways.append([pol(101, 8.0), pol(101, 31.0), 1.2])                               # out to the brink on both sides
	ways.append([pol(-135, 8.6), Vector2(-9.6, 13.1), 1.2])
	ways.append([Vector2(-9.6, 13.1), Vector2(-29.0, 13.1), 1.0])
	ways.append([Vector2(-7.0, 18.6), Vector2(-2.0, 18.6), 0.9])                    # the Tree of Life's ring to the walk up from the gates
	ways.append([TREE + Vector2(-2.4, 4.4), pol(-151, 31.0), 0.9])                 # ...and to the brink


# Is a spot paved (`more` metres wider than the paving)?
func _way(x: float, z: float, more: float) -> bool:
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
	var t := Vector2(x, z).distance_to(TREE)
	if t > 4.3 - more and t < 5.7 + more:                                       # round the Tree of Life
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


# Is a spot inside the pool at the cascade's foot, out to the middle of its rim? (Its own floor is lower than the paving round it: paving any further in
# lies on the turquoise tiles. Jan 1 2027, Sara.)
func _pool(x: float, z: float) -> bool:
	return z > -10.3 and Vector2(x / 1.44, (z + 10.1) / 3.08).length() < 1.0


# Is a spot well under the paving, a building or the pool? (No lawn there: its blades would come up through the floor.)
func _bare(x: float, z: float) -> bool:
	if _pool(x, z) or _way(x, z, -0.6):
		return true
	for b: Rect2 in [Rect2(CLOISTER.x - 5.2, CLOISTER.y - 7.8, 15.4, 15.6), Rect2(CLOISTER.x - 10.8, CLOISTER.y - 4.0, 6.0, 8.0), Rect2(CAFE.x - 4.0, CAFE.y - 3.6, 8.0, 7.2)]:
		if b.has_point(Vector2(x, z)):
			return true
	return false


# Is a spot in the lawn let into terrace i?
func _lawn(i: int, x: float, z: float) -> bool:
	if i > 1:
		return false
	var r := Vector2(x, z).length()
	return level(x, z) == i + 1 and r > float(TERR[i][0]) + 5.0 and r < R + 0.5 and _side(x, z, float(TERR[i][1])) > 1.0 and _side(x, z, float(TERR[i + 1][1])) < -1.2


func grounds() -> void:
	var all := Rect2(-HALF, -HALF, HALF * 2, HALF * 2)
	# lawn all over, but where the marble goes
	paint("grass", -0.06, 0.12, all, func(x, z): return Vector2(x, z).length() < R + 0.6 and level(x, z) == 0 and not _bare(x, z), {"color": "#fff6d2", "smooth": 1.0})
	paint("marble", 0.0, 0.09, all, func(x, z): return _way(x, z, 0.4) and not _pool(x, z), {"style": 1, "smooth": 0.8, "color": WARM})
	paint("marble", 0.0, 0.12, all, func(x, z): return _way(x, z, 0.0) and not _pool(x, z), {"style": 0, "smooth": 0.8, "color": WARM})


# --- the terraces: marble bodies, a pale lawn let into each, and what faces them (marble_garden.gd): walls, steps, a pier over every joint
func terraces() -> void:
	for i in 3:
		var t: Array = TERR[i]
		var y := LV * i
		var box := Rect2(-30, -HALF, 60, 28)
		paint("marble", y, LV, box, func(x, z): return _on(i, x, z, 0.05), {"style": i % 2, "smooth": 0.5, "color": WARM})
		if i < 2:
			paint("grass", y + LV - 0.04, 0.09, box, func(x, z): return _lawn(i, x, z), {"color": "#fff6d2", "smooth": 0.8})
		# the cascade down the middle, a pier either side of it
		var fz: float = t[2]
		put("cascade_stair", Vector2(0, -(fz - 1.2)), 0, y)
		k.take(0, -(fz - 1.2), 8.8, 3.4, 0.0, "cascade")
		for s: float in [-1.0, 1.0]:
			_front(t, y, s, i)
	put("cascade_pool_slim", Vector2(0, -(12.5 - 2.4 - 1.8)), 0, 0.08)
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
			run([at, to], ["steps"], y, s, 0, false, at != pol(w * s, r))
		else:
			run([at, to], ["wall"], y, s, e[1], i == 2, at != pol(w * s, r))
		at = to
	pier(pol(w * s, r), -w * s, y, 1)


# Lengths from joint to joint. `look`: the wall's; `rail`: a balustrade along the walls' tops. A pier over every joint but the last
# (nor the first, when `first` is false: the corner has one of its own).
func run(at: Array, what: Array, y: float, s: float, look: int, rail: bool, first := true) -> void:
	for i in what.size():
		var p: Vector2 = at[i]
		var q: Vector2 = at[i + 1]
		var long := p.distance_to(q)
		var c := (p + q) * 0.5
		# the good side looks down: to the middle along a front, away from the axis along a side
		var n := (q - p).normalized().orthogonal() * -s
		var yaw := rad_to_deg(atan2(n.x, n.y))
		if i > 0 or first:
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
	k.b("tree_of_life", TREE.x, TREE.y, 20, {"look": 0, "loose": true})
	k.take(TREE.x, TREE.y, 5.0, 5.0, 0.0, "tree of life")
	k.b("pearly_gates", 0, 23.0, 0, {"look": 0})
	k.b("cloister", CLOISTER.x, CLOISTER.y, 90, {"look": 0})
	k.b("halo_cafe", CAFE.x, CAFE.y, -90, {"look": 1})
	bp("cloud_villa", 128, 24, {"look": 1})
	k.b("glory_rotunda", 0, -28.3, 0, {"look": 0, "pad": 0.1})
	k.b("glory_cupola", 9.6, -27.2, 0, {"look": 0, "loose": true})
	k.take(9.6, -27.2, 3.6, 3.6, 0.0, "cupola")
	k.b("cloud_tower", -10.2, -28.8, 20, {"look": 1, "scale": 0.75, "loose": true})
	k.take(-10.2, -28.8, 5.6, 5.6, 0.0, "tower")
	bp("waterfall", -63, 30.3, {"look": 2, "pad": 0.1})
	k.b("fountain_medium_holy", 0, 14.4, 0, {"look": 1})


func edge() -> void:
	# past the wall, at the height of the floor behind it: gilt balustrade round the terraces, pearl and gold railing round the rest
	for e: Array in [[-28.0, 28.0, 3, 11], [28.0, 40.0, 2, 2], [-40.0, -28.0, 2, 2], [40.0, 52.0, 1, 2], [-52.0, -40.0, 1, 2]]:
		for i in e[3]:
			var a := pol(lerpf(e[0], e[1], float(i) / e[3]), R + 0.5)
			var b := pol(lerpf(e[0], e[1], (i + 1.0) / e[3]), R + 0.5)
			var mid := (a + b) * 0.5
			put("gilt_balustrade", mid, 180.0 - rad_to_deg(atan2(mid.x, -mid.y)), e[2] * LV, {"size": [snappedf(a.distance_to(b) / 3.0, 0.001), 1.0, 1.0]})
			if i > 0:
				put("garden_pier", a, 180.0 - rad_to_deg(atan2(a.x, -a.y)), e[2] * LV - 1.52, {"look": 0})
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
	var big := snappedf(dice.randf_range(0.9, 1.15), 0.01)       # (even: a stretched cloud looks it)
	# every other one on the sun's side with gold on its edges
	put(kind, p, -deg + dice.randf_range(-12.0, 12.0) + (180.0 if dice.randf() < 0.5 else 0.0), y, {"look": int(p.x + p.y > 0.0 and int(deg) % 2 == 0), "scale": big})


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
			["oak", 158.0, 20.6, 1.0], ["maple", -128.0, 26.6, 0.9], ["oak", 95.0, 28.6, 0.85], ["maple", 136.0, 14.6, 0.8], ["maple", -159.6, 25.6, 0.8], ["park_round", -136.0, 12.6, 0.8],
			["park_round", 79.0, 34.0, 0.62], ["park_round", 111.0, 34.0, 0.7], ["park_round", 141.0, 34.0, 0.62], ["park_round", 163.0, 34.0, 0.66],
			["park_round", -100.0, 34.0, 0.6], ["park_round", -131.0, 34.0, 0.7], ["park_round", -164.0, 34.0, 0.62]]:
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
	k.b("flowers_rose_arch", -11.2, 13.1, 90, {"loose": true, "scale": 1.15})
	k.take(-11.2, 13.1, 1.4, 3.0, 0.0, "arch")
	k.take(pol(101, 14.2).x, pol(101, 14.2).y, 2.0, 3.0, 0.0, "arch")
	for e: Array in [[147, 12.0], [-119, 28.8]]:
		bp("flowers_bed_round", e[0], e[1])
	bp("wayside_shrine", 163, 28.4, {"look": 0}, 180.0)
	# the garden in the middle, low, so that the eye goes over it: yellow and white in rings
	for i in 4:                                        # four bent troughs with a way in between them, a gold ball on every end and corner
		var at := [pol(90.0 * i + 9.0, 4.7), pol(90.0 * i + 45.0, 4.7), pol(90.0 * i + 81.0, 4.7)]
		for j in 3:
			put("garden_pier", at[j], -(90.0 * i + 9.0 + 36.0 * j), LAWN - 1.55, {"look": 0})
		for j in 2:
			var q: Vector2 = (at[j] + at[j + 1]) * 0.5
			planter(q, 180.0 - (90.0 * i + 27.0 + 36.0 * j), 0.85, snappedf(at[j].distance_to(at[j + 1]) / 3.0, 0.001), 0.89)
	k.b("divine_gilded_bush", 0, 0, 0, {"loose": true, "scale": 1.5})
	for i in 6:
		var q := Vector2.from_angle(TAU * i / 6.0) * 1.25
		k.b("flowers_roses_yellow", q.x, q.y, i * 40, {"loose": true, "scale": 1.15})
	for i in 9:
		var q := Vector2.from_angle(TAU * (i + 0.5) / 9.0) * 2.3
		k.b(["flowers_daisies", "divine_halo_flowers", "flowers_roses_yellow"][i % 3], q.x, q.y, i * 70, {"loose": true, "scale": 1.2})
	k.take(0, 0, 7.6, 7.6, 45.0, "the garden in the middle")
	# the cloister's front: a low planted wall either side of its gateway
	for s: float in [-1.0, 1.0]:
		var q := Vector2(CLOISTER.x + 10.95, CLOISTER.y + 5.0 * s)
		planter(q + Vector2(0, 1.35), 90, 1.0, 0.9)
		planter(q - Vector2(0, 1.35), 90, 1.0, 0.9)
		k.take(q.x, q.y, 5.6, 1.0, 90, "planted wall")
	# its pale stone is cold in the shade: warm light in the chapter room and in two corners of the walks
	k.light(CLOISTER.x - 8.0, 3.1, CLOISTER.y, "#ffcf8a", 9.0, 2.2)
	k.light(CLOISTER.x - 3.7, 2.9, CLOISTER.y - 6.2, "#ffcf8a", 9.0, 1.8)
	k.light(CLOISTER.x + 8.7, 2.9, CLOISTER.y + 6.2, "#ffcf8a", 9.0, 1.8)
	# gold wings beside its gateway, a gilt rail along the tops of the three walls that show
	for s: float in [-1.0, 1.0]:
		put("holy_sconce", Vector2(CLOISTER.x + 10.52, CLOISTER.y + 2.3 * s), 90, 3.0, {"scale": 1.9})
		crest(Vector2(CLOISTER.x + 10.22, CLOISTER.y + 1.25 * s), Vector2(CLOISTER.x + 10.22, CLOISTER.y + 7.7 * s), 2, 90)
		crest(Vector2(CLOISTER.x + 10.22, CLOISTER.y + 7.7 * s), Vector2(CLOISTER.x - 5.2, CLOISTER.y + 7.7 * s), 5, 90.0 - 90.0 * s)
	# more of them: before the rotunda, along the walk at the brink, and by the gates
	for s: float in [-1.0, 1.0]:
		planter(Vector2(6.9 * s, -24.6), 0, 0.9, 0.9, 1.0)
		k.take(6.9 * s, -24.6, 2.8, 0.9, 0.0, "trough")
	for d: float in [92.0, 126.0, 152.0, 171.0, -171.0, -147.0, -119.0]:
		var q := pol(d, 34.7)
		planter(q, -d, 0.85)
		k.take(q.x, q.y, 3.0, 0.9, -d, "trough")
	# the cloister's long blank walls: roses up them, a bed at their foot
	for i in 4:
		var x := -24.2 + i * 4.0
		if i % 2 == 0:
			k.b("flowers_roses_climbing", x, CLOISTER.y + 8.36, 0, {"loose": true, "size": [1.5, 1.35, 1.0]})
		k.b("divine_gilded_bush" if i == 1 else "flowers_roses_yellow", x + 2.0, CLOISTER.y + 8.9, i * 50, {"pad": 0.0, "loose": true})
		k.b("flowers_daisies", x + 0.8, CLOISTER.y + 8.75, i * 90, {"pad": 0.0, "loose": true})
		if i % 2:
			k.b("flowers_roses_climbing", x, CLOISTER.y - 8.36, 180, {"loose": true, "size": [1.5, 1.35, 1.0]})
	# flowers in drifts: yellow and white, a little blue
	var low := ["flowers_roses_yellow", "flowers_daisies", "divine_gilded_bush", "divine_halo_flowers", "flowers_roses_white", "divine_starbells", "divine_lilies", "flowers_daisies", "divine_feather_fern"]
	for e: Array in [[137, 11.6], [152, 13.6], [-131, 11.7], [-147, 14.6], [117, 15.6], [167, 16.6], [-168, 17.6], [-116, 11.6], [99, 26.0], [61, 23.5], [58, 18.0], [-59, 17.5], [-57, 21.5],
			[147, 29.0], [-150, 12.6], [-154, 28.6], [-36.5, 22.4], [36.5, 22.4], [-31, 28.4], [31, 28.4], [-49, 26.0], [49, 26.0], [26, 14.6], [-26, 14.6], [22, 31.5], [-7, 33.4], [172, 28.0]]:
		for i in 5:
			var c := pol(e[0], e[1]) + Vector2.from_angle(TAU * i / 5.0 + float(e[0])) * (0.75 + 0.35 * (i % 2))
			if k.room_at(c.x, c.y) > 0.8 and k.edge.within(c.x, c.y, 0.6):
				k.b(low[(i + int(e[1])) % low.size()], c.x, c.y, i * 70, {"pad": 0.0})
	# and all along the railing, so that the brink is a garden too
	var i := 0
	var d := 64.0
	while d < 297.0:
		if d < 174.0 or d > 186.0:
			for o: float in [-0.6, 0.6]:
				var c := pol(d + o * 1.5, 34.35 + 0.35 * cos(o * 3.0 + i))
				if k.room_at(c.x, c.y) > 0.5:
					k.b(["flowers_roses_yellow", "flowers_daisies", "flowers_daisies", "flowers_roses_yellow", "flowers_daisies", "flowers_roses_white"][(i + int(o * 2.0) + 6) % 6], c.x, c.y, d * 7.0, {"loose": true, "scale": 1.15})
		d += 9.5
		i += 1
	k.fx("feathers", 0, 0.2, 0, {"scale": 2.0})
	k.fx("petals", pol(-41, 27).x, LV, pol(-41, 27).y)


# A gilt rail on top of the cloister's wall, `n` lengths of it with a slim pier between them (their feet are inside the wall).
func crest(a: Vector2, b: Vector2, n: int, yaw: float) -> void:
	var top := LAWN + 6.2
	for i in n:
		put("gilt_balustrade", a.lerp(b, (i + 0.5) / n), yaw, top, {"size": [snappedf(a.distance_to(b) / n / 3.0, 0.001), 1.0, 1.0]})
	for i in range(0 if n < 5 else 1, n + 1):      # (the front's last pier stands on the corner)
		put("garden_pier", a.lerp(b, float(i) / n), yaw, top - 1.52, {"look": 0, "size": [0.72, 1.0, 0.72]})


# A low marble trough of yellow blossom: a length of garden wall let down into the ground until `high` metres show.
# `back`: where its plain back shows, a second length stands against it, facing the other way (that much of its width; a hair lower, so
# that no two tops lie in one plane).
func planter(p: Vector2, yaw: float, high: float, wide := 1.0, back := 0.0) -> void:
	put("garden_wall", p, yaw, floor_y(p.x, p.y) + high - 1.52, {"look": 1, "size": [wide, 1.0, 1.0]})
	if back > 0.0:
		var q := p - Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw))) * 0.45
		put("garden_wall", q, yaw + 180.0, floor_y(p.x, p.y) + high - 1.535, {"look": 0, "size": [snappedf(wide * back, 0.001), 1.0, 1.0]})


# Heaps of yellow and white at the water's edge and at the foot of the terraces, each on a bed let into the marble.
const HEAPS := [[4.75, -10.6, 0.75, 1.35, 0.0], [4.45, -7.3, 0.6, 0.95, -34.0], [8.9, -8.5, 0.55, 1.2, 46.0]]     # x, z, half sizes, turned

func _heap(x: float, z: float, more: float) -> bool:
	for h: Array in HEAPS:
		var q := (Vector2(absf(x), z) - Vector2(h[0], h[1])).rotated(deg_to_rad(h[4]))
		if Vector2(q.x / (h[2] + more), q.y / (h[3] + more)).length() < 1.0:
			return true
	return false


func heaps() -> void:
	paint("grass", 0.08, 0.09, Rect2(-12, -14, 24, 9), func(x, z): return _heap(x, z, 0.0), {"color": "#fff6d2", "smooth": 0.8}, 0.25)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for h: Array in HEAPS:
		for s: float in [-1.0, 1.0]:
			k.take(h[0] * s, h[1], h[2] * 2.0, h[3] * 2.0, h[4] * s, "flowers")
			var n := int(round(h[2] * h[3] * 14.0))
			for i in n:                                      # (a sunflower's spiral: even, never in rows)
				var a := i * 2.39996
				var f := sqrt((i + 0.5) / n)
				var q := (Vector2(cos(a) * h[2], sin(a) * h[3]) * f * 0.86).rotated(-deg_to_rad(h[4]))
				# tall in the middle, low at the rim
				var kind: String = ["flowers_roses_yellow", "flowers_roses_white", "flowers_roses_yellow", "divine_gilded_bush", "flowers_roses_yellow"][i % 5] if f < 0.62 else ["flowers_daisies", "flowers_roses_yellow", "flowers_daisies"][i % 3]
				k.b(kind, (h[0] + q.x) * s, h[1] + q.y, dice.randi_range(0, 359), {"loose": true, "scale": snappedf(dice.randf_range(1.0, 1.25) * (1.15 if f < 0.62 else 0.95), 0.01)})


func _tree(kind: String, deg: float, r: float, big: float) -> void:
	var p := pol(deg, r)
	# (only its trunk stands in the way: the crown reaches over whatever is near)
	put(kind, p, fposmod(deg * 3.0, 360.0), k.floor_at(p.x, p.y), {"look": 4, "scale": big})
	k.take(p.x, p.y, 1.7, 1.7, 0.0, "tree")


func things() -> void:
	# the cafe's tables outside, its cakes, and jars and cups inside
	for e: Array in [[12.6, -7.6], [12.4, -4.4], [12.6, -1.2]]:
		k.prop("restaurant/table_round_A_small", e[0], e[1])
		for i in 2:
			var a: float = TAU * i / 2.0 + float(e[1])
			k.prop(["restaurant/chair_A", "restaurant/chair_B"][i], e[0] + cos(a) * 1.25, e[1] + sin(a) * 1.25, fposmod(270.0 - rad_to_deg(a), 360.0))
	k.prop("cake_tiered", 14.7, 1.0)
	k.prop("cupcake_giant", 10.4, 1.2)
	k.prop("flower_vase_roses", 14.7, -6.2)
	k.prop("restaurant/menu", 10.6, -9.2, 270)
	k.fill("cafe", 6, ["restaurant/jar_A_large", "cake_layer", "restaurant/jar_D_medium", "flower_vase_roses", "restaurant/menu", "restaurant/jar_C_medium"], self)

	# the band on the west terrace
	pp("band_harpsichord", -33.6, 24.6, 10)
	pp("band_violin", -36.6, 25.6)
	pp("band_lute", -31.4, 21.6)
	pp("restaurant/chair_A", -33.15, 23.57, 190.4)   # (at the harpsichord's keys)
	pp("band_organ", -34.6, 28.8)
	pp("band_xylophone", -31.6, 30.4)
	pp("dungeon/stool", -36.2, 28.0)
	pp("med_candles", -30.8, 33.2)
	k.fx("notes", pol(-33.6, 25.5).x, LV * 2 + 0.4, pol(-33.6, 25.5).y)
	# the library on the east one
	for e: Array in [["bookcase_tall_holy", 31.6, 25.0], ["bookcase_tall_holy", 34.5, 25.0], ["bookshelf_low_holy", 37.4, 25.0], ["bookcase_tall_holy", 36.0, 28.8], ["bookshelf_low_holy", 31.6, 29.6]]:
		pp(e[0], e[1], e[2])
	pp("med_lectern", 32.4, 22.2)
	pp("books", 30.6, 22.8)
	pp("furniture/book_set", 36.6, 26.6)
	pp("books", 33.6, 27.0)
	pp("restaurant/chair_B", 31.4, 20.4, 180)
	pp("furniture/lamp_standing", 36.4, 20.4)
	# the lower terrace: benches with a view, trunks, the beehive under the trees
	for s: float in [-1.0, 1.0]:
		pp("bench", 19.5 * s, 16.3)
		pp("city/bench", 45.6 * s, 19.4, 0)
		pp("flower_vase_roses", 20.6 * s, 15.6)
		pp("flower_pot_geraniums", 40.0 * s, 15.4)
		pp("dungeon/candle_triple", 13.4 * s, 20.6)
	pp("beehive", 44.2, 28.6)
	pp("honey_pot", 48.8, 29.6)
	pp("med_apples", -44.2, 28.4)
	pp("flower_bucket_tulips", -48.8, 30.0)
	pp("furniture/pillow_A", -47.2, 22.6)
	pp("med_wheel", 47.4, 22.6)
	# round the rotunda
	pp("med_jar", 14.4, 32.6)
	pp("dungeon/chest_gold", 23.0, 33.0)
	pp("dungeon/chest_gold", -9.5, 33.8)
	pp("med_throne", -4.0, 33.6)
	pp("dungeon/trunk_medium_A", 25.8, 30.4)
	pp("flower_vase_roses", 14.8, 24.2)
	pp("med_candles", -15.0, 24.0)
	for e: Array in [["med_throne", 0.0, -30.4, 0], ["med_candles", -1.5, -30.2, 0], ["med_candles", 1.5, -30.2, 0], ["flower_vase_roses", -2.6, -26.8, 0], ["furniture/book_set", 2.5, -27.0, 200]]:
		k.prop(e[0], e[1], e[2], e[3], 0.35)      # (on the rotunda's own floor)
	k.around(["bench", "flower_vase_roses", "dungeon/trunk_small_C"], 9.6, -27.2, 2.6, 4.4)
	k.prop("bench", -8.3, -23.0, 180)
	k.prop("flower_pot_geraniums", -4.6, -23.5)
	k.prop("furniture/armchair", 5.6, -32.8, 320)
	# round the ring
	for d: float in [82.0, 142.0, 218.0, 282.0]:
		pp("bench", d, 10.0 if d < 280.0 else 8.7)
		pp("flower_vase_roses" if int(d) % 4 else "flower_pot_geraniums", (d + 9.0) if d < 280.0 else 268.0, 10.1 if d < 280.0 else 8.9)
	pp("city/bench", 99.0, 20.6)
	pp("books", 131.5, 10.2)
	# in the cloister: under the arcades, out on the lawn, and in the chapter room
	for e: Array in [["med_lectern", -23.0, -5.3, 90], ["books", -20.0, -5.6, -1], ["dungeon/candle_triple", -24.2, -4.9, -1], ["med_throne", -26.9, -1.7, 90], ["bookshelf_low_holy", -16.6, 7.0, 180],
			["dungeon/chair", -22.0, 7.2, 180], ["dungeon/table_small", -20.6, 7.2, 0], ["med_jar", -12.0, 6.6, -1], ["dungeon/trunk_medium_B", -12.2, -4.6, 90], ["flower_pot_geraniums", -20.6, 2.8, -1],
			["med_candles", -26.9, 2.9, -1], ["dungeon/barrel_small", -24.0, 7.0, -1]]:
		k.prop(e[0], e[1], e[2] + CLOISTER.y - 1.0, e[3], 0.15)
	k.fill("chapter room", 3, ["books", "furniture/book_set", "dungeon/candle_triple", "med_jar"], self, 0.3, 1.8)
	# at the gates, and in the lawns beyond
	for e: Array in [["dungeon/trunk_large_B", 5.0, 29.6], ["dungeon/trunk_medium_A", 6.4, 28.8], ["dungeon/trunk_small_C", 4.4, 28.4], ["city/bench", -5.6, 29.4], ["flower_bucket_tulips", -7.6, 28.4], ["bench", 9.8, 17.0],
			["flower_bucket_tulips", -4.6, 16.6], ["flower_pot_geraniums", 4.7, 15.8], ["bench", 5.2, 12.6], ["bench", -5.4, 10.4], ["sport_bicycle", 9.4, 25.6]]:
		k.prop(e[0], e[1], e[2])
	k.around(["bench", "flower_vase_roses", "honey_pot", "dungeon/trunk_medium_C"], pol(99, 28).x, pol(99, 28).y, 0.5, 5.0)
	k.around(["furniture/book_set", "flower_pot_geraniums", "city/bench", "band_guitar"], pol(158, 25).x, pol(158, 25).y, 0.5, 5.0)
	k.around(["med_jar", "bench", "flower_bucket_tulips"], pol(-114, 30).x, pol(-114, 30).y, 0.5, 5.0)
	k.around(["bench", "med_apples", "flower_vase_roses", "beehive"], pol(66, 25).x, pol(66, 25).y, 0.5, 5.0)
	k.around(["med_bucket", "flower_pot_geraniums", "dungeon/barrel_small"], pol(-58, 20).x, pol(-58, 20).y, 0.5, 4.0)
	k.around(["dungeon/barrel_small", "flower_bucket_tulips", "bench", "med_wheel"], 11.0, 26.0, 0.5, 4.5, 0.8)
	k.around(["plush_raccoon", "furniture/pillow_A", "flower_pot_geraniums", "bread_basket", "bench", "books", "dungeon/candle_triple", "honey_pot"], TREE.x, TREE.y, 5.2, 7.6, 0.8)
	k.around(["restaurant/table_round_A_small", "restaurant/chair_B", "cake_layer", "flower_vase_roses"], 11.5, 13.5, 0.5, 4.0)
