# The Last Resort (Dec 23 2026): a small holiday island at noon where both sides take their time off. The angels come in by boat: from the
# landing stage the eye goes over a turquoise bay to a pale beach under rows of red and white parasols, a low headland of dark rock behind
# them with green spilling over it, and up there the tiered hotel with its pool and diving board, and the striped lighthouse. Beside the
# beach a bar with a foam party, a "hot tub" of lava, a camp, a surf corner and a gift shop.
#   godot --headless --path . -s res://tools/new_maps/last_resort.gd            (to tools/previews; -- --ship writes the game's map)
# North is -z. A bearing is degrees from east (90 = south). Every place and number is a first guess.
extends SceneTree

const Foam = preload("res://scripts/beach_foam.gd")

const HALF := 38.0
const SAND := 0.68              # the beach's top (the sea lies at 0.46 round it: over the scenery's own sand past the walls)
const SEA := 0.46
const WADE := 5.0               # how far out you can wade: the wall (Dec 29: it was 3, which left a strip of water 0.9 m wide)
const LV := 2.0                 # how high the headland stands over the beach
const TOP := SAND + LV          # its bare top; paving and lawn lie on it:
const PAVED := TOP + 0.08
const LAWN := TOP + 0.05
const RISERS := 7               # of the stone steps
# how far out the shore is by bearing: [degrees, metres in (-) or out, how wide in degrees]
const SHORE := 31.6
const BUMPS := [[95.0, -13.5, 24.0], [205.0, 2.6, 15.0], [150.0, 1.6, 12.0], [52.0, 2.8, 13.0], [-20.0, 1.6, 13.0], [178.0, -1.6, 8.0], [272.0, 1.8, 24.0], [-46.0, 1.4, 12.0]]
const BAY := [95.0, 10.4, 20.0]                 # how much further out the wall stands in the bay: the landing stage is inside it
# the headland's front, west to east; the steps up it: [where along it (x, z), half their width]
const FRONT := [Vector2(-42, -0.6), Vector2(-36, -1.4), Vector2(-30, -2.6), Vector2(-24, -3.8), Vector2(-19.5, -5.6), Vector2(-16.0, -6.2), Vector2(-11.5, -4.9), Vector2(-6, -4.2), Vector2(0, -4.4),
		Vector2(6.2, -5.4), Vector2(10.6, -5.2), Vector2(13.4, -7.2), Vector2(16.4, -11.2), Vector2(20, -14.6), Vector2(25, -16.2), Vector2(30, -16.6), Vector2(36, -16.2), Vector2(42, -15.6)]
const STEPS := [[Vector2(-16.0, -6.2), 1.6], [Vector2(6.2, -5.4), 2.4], [Vector2(14.9, -9.2), 1.7]]
const SCRAMBLES := [Vector2(-26.4, -3.3), Vector2(-3.4, -4.3), Vector2(21.4, -15.1)]      # rocks to climb up between the steps
const HOTEL := Vector2(-3.0, -21.9)
const POOL := Vector2(-3.0, -10.5)              # below its diving board: a walk, a run and a leap off it all land in the water
const LIGHTHOUSE := Vector2(-25.4, -11.6)
const SHOP := Vector2(-24.2, 6.2)
const BAR := Vector2(24.4, 5.8)
const TUB := Vector2(24.6, -7.0)
const PARTY := Vector2(12.6, 4.4)
const STAGE := Vector2(-2.0, 22.0)              # the landing stage: the angels' start
# paved ways on the headland: [half their width, points...]
const WAYS := [[2.0, Vector2(3.0, -8.6), Vector2(6.2, -5.0)], [1.2, Vector2(-9.0, -9.6), Vector2(-15.6, -9.9), Vector2(-20.6, -9.7)], [1.5, Vector2(-16.0, -9.9), Vector2(-16.0, -6.0)],
		[1.2, Vector2(4.0, -11.4), Vector2(9.4, -12.2), Vector2(14.0, -10.0)], [1.1, Vector2(9.4, -12.2), Vector2(12.4, -17.0)], [1.1, Vector2(-14.4, -9.9), Vector2(-15.4, -16.6)], [1.3, Vector2(-9.6, -8.4), Vector2(-11.2, -7.6)],
		[1.4, Vector2(-14.0, -8.5), Vector2(-13.8, -6.95), Vector2(-11.6, -7.0)]]      # (Jan 1 2027: the corner between the diving board, the rock and the steps was a scrap of lawn with stairs for an edge)
const TERRACE := Rect2(-10.6, -17.6, 18.8, 11.4)   # round the pool and before the hotel
var k
var front := PackedVector2Array()       # FRONT, rounded
var line := []                          # the wall, by bearing: shares of HALF
var ledges := []                        # [middle, yaw, top, metres of face]: the rock along the front
var noise := FastNoiseLite.new()


func _bump(b: Array, a: float) -> float:
	var d := rad_to_deg(angle_difference(deg_to_rad(b[0]), a)) / float(b[2])
	return float(b[1]) * exp(-0.5 * d * d)


func shore(a: float) -> float:
	var v := SHORE
	for b: Array in BUMPS:
		v += _bump(b, a)
	return v + 0.4 * sin(5.0 * a + 1.0) + 0.2 * sin(9.0 * a)


# Metres out to sea (minus: on land), about.
func out(x: float, z: float) -> float:
	return Vector2(x, z).length() - shore(atan2(z, x))


# Metres south of the headland's front (minus: on it). At its two ends it runs on out to sea.
func south(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 1e9
	var side := 1.0
	for i in front.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, front[i], front[i + 1])
		var d := p.distance_to(q)
		if d < best:
			best = d
			side = signf((front[i + 1] - front[i]).cross(p - front[i]))
	return best * side


func seg(p: Vector2, w: Array) -> float:
	var best := 1e9
	for i in range(1, w.size() - 1):
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[i], w[i + 1])))
	return best


# Is a spot of the headland paved (`more` metres wider than the paving)?
func paved(x: float, z: float, more := 0.0) -> bool:
	var p := Vector2(x, z)
	return TERRACE.grow(more).has_point(p) or p.distance_to(HOTEL + Vector2(0, 0.4)) < 7.6 + more or WAYS.any(func(w): return seg(p, w) < float(w[0]) + more)


# How high the floor really is there: what stands on paving, lawn or cinders must not sink in.
func floor_y(x: float, z: float) -> float:
	var p := Vector2(x, z)
	if south(x, z) < 0.0:
		return PAVED if paved(x, z) else LAWN
	if p.distance_to(TUB) < 5.7:
		return SAND + 0.06
	if party_floor(x, z):
		return SAND + 0.08
	var o := out(x, z)
	for i in LAPS.size():
		if o < float(LAPS[i][0]) + wash(x, z, i):
			return float(LAPS[i][1])
	for i in UNDER.size():
		if o < float(UNDER[i][0]) + wash(x, z, i + LAPS.size()):
			return float(UNDER[i][1])
	return BED


func party_floor(x: float, z: float, more := 0.0) -> bool:
	return Vector2(x, z).distance_to(PARTY) < 6.5 + more or (x > 17.0 - more and x < BAR.x + 4.1 + more and absf(z - BAR.y) < 5.1 + more)


func paint(kind: String, y: float, thick: float, box: Rect2, is_in: Callable, more := {}, cell := 0.5) -> void:
	var rows := PackedStringArray()
	for j in int(round(box.size.y / cell)):
		var s := ""
		for i in int(round(box.size.x / cell)):
			s += "1" if is_in.call(box.position.x + (i + 0.5) * cell, box.position.y + (j + 0.5) * cell) else "0"
		rows.append(s)
	if more.has("least"):
		_drop(rows, more["least"])
		more.erase("least")
	var d := {"y": y, "thick": thick, "cells": "/".join(rows), "cell": cell}
	d.merge(more, true)
	k.g(kind, box.get_center().x, box.get_center().y, box.size.x, box.size.y, d)


# Takes the crumbs out of a painted patch: every island of fewer cells than `least`.
func _drop(rows: PackedStringArray, least: int) -> void:
	var seen := {}
	for j in rows.size():
		for i in rows[j].length():
			if rows[j][i] == "0" or seen.has(Vector2i(i, j)):
				continue
			var isle: Array[Vector2i] = [Vector2i(i, j)]
			seen[isle[0]] = true
			var at := 0
			while at < isle.size():
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
					var q := isle[at] + d
					if q.x >= 0 and q.y >= 0 and q.y < rows.size() and q.x < rows[q.y].length() and rows[q.y][q.x] == "1" and not seen.has(q):
						seen[q] = true
						isle.append(q)
				at += 1
			if isle.size() < least:
				for q in isle:
					rows[q.y] = rows[q.y].left(q.x) + "0" + rows[q.y].substr(q.x + 1)


# A piece at a height of its own, whatever floor is under it.
func put(kind: String, p: Vector2, yaw: float, y: float, more := {}) -> void:
	var d := {"y": y - k.floor_at(p.x, p.y), "loose": true}
	d.merge(more, true)
	if "/" in kind:
		k.m(kind, p.x, p.y, yaw, d)
	else:
		k.b(kind, p.x, p.y, yaw, d)


func _initialize() -> void:
	noise.seed = 5
	noise.frequency = 0.12
	for i in range(1, FRONT.size() - 2):
		for j in 6:
			front.append((FRONT[i] as Vector2).cubic_interpolate(FRONT[i + 1], FRONT[i - 1], FRONT[i + 2], j / 6.0))
	for i in 180:
		var a := TAU * i / 180.0
		var r := shore(a)
		var p := Vector2.from_angle(a) * r
		# on the headland the wall stands at the brink; along the beach you can wade out, and in the bay out to the landing stage
		r += lerpf(0.15, WADE + _bump(BAY, a), smoothstep(-1.5, 1.5, south(p.x, p.y)))
		line.append(minf(r, (HALF - 0.4) / maxf(absf(cos(a)), absf(sin(a)))) / HALF)
	k = load("res://tools/new_maps/kit.gd").new("The Last Resort", HALF, 21, {"time": "day", "weather": "sunny_cloudy", "backdrop": "ocean", "sky": "high_noon",
			"ground_color": "#e8d3a0", "wall_color": "#e8d3a0", "outline": line})
	k.floors = floor_y
	k.stand("gift shop", "shop", 2, SHOP.x, SHOP.y, 90, self)
	k.stand("bungalow west", "cottage", 2, -17.6, -20.6, 28, self)
	k.stand("bungalow east", "cottage", 1, 14.8, -21.2, -30, self)
	for i in 4:
		await physics_frame
	sea()
	beach()
	headland()
	buildings()
	bay()
	parasols()
	party()
	tub()
	green()
	things()
	k.starts(STAGE, Vector2(9.6, -27.0))
	# (the stage stands over the water: its start stands on the boards)
	for p: Dictionary in k.pieces:
		if p["type"] == "angel_spawn":
			p["pos"][1] = snappedf(STAGE_TOP + 0.12, 0.001)
	k.shrine(5.8, 8.8, SAND)   # (on the open sand in the middle of the beach)
	k.finished = true
	k.save("last_resort")
	quit()


func sea() -> void:
	# one sheet of water, out to the horizon: from the lighthouse the scenery's own darker sea shows nowhere, and its islands and boats stand
	# in ours. One wades in it, up to the ankles, as far as the wall (Dec 29: it was a sheet one walked on); it is clear by the beach and
	# lets nobody see into it further out (water_deep.gd "shore"), so the block
	# under it, its bed, shows only there. (A plain block: under the water nobody sees the grain of real sand)
	k.other({"type": "block", "pos": [0, BED - 0.06, 0], "size": [400, 0.12, 400], "color": BED_LOOK})
	k.other({"type": "water", "pos": [0, SEA + 0.03 - DEEP, 0], "size": [4000, 0.06, 4000], "depth": DEEP, "wade": true, "bare": true, "shore": clear_line()})


# How far from the middle the water is clear, and from where on it is the open sea, by bearing (none of it clear under the rock in the north).
func clear_line() -> Array:
	var out_line := []
	for i in 180:
		var a := TAU * i / 180.0
		var w := _edge(a)
		var rock := 1.0 - smoothstep(-1.5, 1.5, south(w.x, w.y))
		var from := w.length()
		var wall: float = float(line[i]) * HALF
		out_line.append(snappedf(lerpf(from + 0.55 * (wall - from), from - 4.0, rock), 0.01))
		out_line.append(snappedf(lerpf(wall + CLEARS, from - 2.0, rock), 0.01))
	return out_line


# The beach runs out into the sea in thin laps, one or two centimetres each: [metres out it reaches, its top]. Every one is a shade wetter
# than the last (DRY to WET), so little that the eye takes them for one slope.
const LAPS := [[-3.2, SAND], [-2.65, 0.662], [-2.1, 0.642], [-1.6, 0.621], [-1.1, 0.6], [-0.65, 0.581], [-0.2, 0.563], [0.25, 0.546], [0.7, 0.53], [1.15, 0.514], [1.6, 0.5], [2.1, 0.486]]
const DRY := Color("#ffffff")
const WET := Color("#dfceb0")
# ...and on under the water, five centimetres each, down to the bed (sea()).
# Bluer and bluer, as sand is under water.
const UNDER := [[2.75, 0.43], [3.4, 0.38]]
const BED := 0.33               # 13 cm under the water: up to the ankles, and a pillow still shows
const UNDER_BLUE := Color("#5cf7ee")
const BED_LOOK := "#89dab5"     # (as that sand would look there, matched by pictures)
const DEEP := 0.2               # what the water is given for a depth: its top is 3 cm less over where it stands (water_deep.gd DOWN)
const CLEARS := 4.0             # how far past the wall one still sees into it

func beach() -> void:
	var south_half := Rect2(-HALF, -18, HALF * 2, HALF + 18)
	for i in LAPS.size():
		# (only as wide as shows, and a little way in under the one before)
		var from: float = LAPS[i - 1][0] - 2.2 if i > 0 else -99.0
		paint("sand", 0.0, LAPS[i][1], south_half, func(x, z): return out(x, z) < float(LAPS[i][0]) + wash(x, z, i) and out(snappedf(x, 2.0), snappedf(z, 2.0)) > from, {"smooth": 1.5, "color": "#" + DRY.lerp(WET, float(i) / (LAPS.size() - 1)).to_html(false)})
	for i in UNDER.size():
		# (kept cheap: it begins only just under the edge of the one before, as the card works
		# out what lies hidden too, and does without the mixing at its edges, which nobody sees under the water)
		var j: int = i + LAPS.size()
		var before: float = UNDER[i - 1][0] if i > 0 else LAPS[-1][0]
		paint("sand", UNDER[i][1] - 0.2, 0.2, south_half, func(x, z): return out(x, z) < float(UNDER[i][0]) + wash(x, z, j) and out(x, z) - wash(x, z, j - 1) > before - 0.9, {"smooth": 1.5, "blend": false, "color": "#" + WET.lerp(UNDER_BLUE, [0.2, 0.5][i]).to_html(false)})
	surf()
	# the party's paving and the bar's forecourt
	paint("crazy", SAND - 0.05, 0.13, Rect2(4, -4, 26, 18), func(x, z): return party_floor(x, z), {"color": "#fff2df", "edge": 0.2, "smooth": 1.0, "wear": 1}, 0.25)


# How the laps swing to and fro along the shore: nearly together, each a little its own way.
func wash(x: float, z: float, i: int) -> float:
	return noise.get_noise_2d(x * 0.7, z * 0.7) * 1.1 + noise.get_noise_2d(x * 1.6 + i * 9.0, z * 1.6) * 0.2


# Where the last lap ends, `more` metres further out, on a bearing: the water's edge.
func _edge(a: float, more := 0.0) -> Vector2:
	var d := Vector2.from_angle(a)
	var r := shore(a) + float(LAPS[-1][0])
	for i in 4:
		r = shore(a) + float(LAPS[-1][0]) + wash(d.x * r, d.y * r, LAPS.size() - 1)
	return d * (r + more)


# Foam (beach_foam.gd): a lacy line all along the water's edge and the foot of the rock, long thin breakers further out, some round the rocks.
const FOAM := SEA + 0.025       # over the water
const LIFT := 0.014             # between two that overlap
const PART := 0.8               # how long a strip of the water's edge is (of 6 m): short enough to follow its bays
const BREAKERS := [5.4, 8.0, 11.0, 14.5, 18.5, 23.0]     # metres out

func surf() -> void:
	var line := PackedVector2Array()
	for i in 721:
		var a := deg_to_rad(i * 0.5 + 270.0)
		var rock := 1.0 - smoothstep(-1.5, 1.5, south(_edge(a).x, _edge(a).y))
		line.append(_edge(a, lerpf(-0.55, 1.5, rock)))      # (its front lies on the wet sand)
	# (an even number of strips, every other one a little higher: where two overlap they never lie in one plane)
	var whole := 0.0
	for i in range(1, line.size()):
		whole += line[i].distance_to(line[i - 1])
	var strips := ceili(whole / (6.0 * PART - Foam.OVERLAP) * 0.5) * 2
	var gone := 0.0
	var n := 0
	for i in range(1, line.size()):
		gone += line[i].distance_to(line[i - 1])
		if n < strips and gone >= whole * n / strips:
			var t := (line[mini(i + 4, line.size() - 1)] - line[maxi(i - 4, 0)]).normalized()
			put("beach_foam", line[i], _yaw(Vector2(-t.y, t.x)), FOAM + LIFT * (n % 2), {"look": 0, "size": [PART, 1.0, 1.0]})
			n += 1
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for j in BREAKERS.size():
		var a := deg_to_rad(-30.0 + 9.0 * j)
		while a < deg_to_rad(212.0):
			var p := Vector2.from_angle(a) * (shore(a) + float(BREAKERS[j]) + dice.randf_range(-0.8, 0.8))
			var long := dice.randf_range(1.2, 2.1)
			if p.distance_to(STAGE + Vector2(0, 3)) > 9.0 and south(p.x, p.y) > 3.0 and dice.randf() < 0.75:
				var out_way := (Vector2.from_angle(a + 0.05) * shore(a + 0.05) - Vector2.from_angle(a - 0.05) * shore(a - 0.05)).normalized()
				put("beach_foam", p, _yaw(Vector2(-out_way.y, out_way.x)) + dice.randf_range(-5.0, 5.0), FOAM + LIFT * (j % 2), {"look": 1, "size": [snappedf(long, 0.01), 1.0, 0.8]})
			a += (long * 6.0 + dice.randf_range(3.0, 9.0)) / p.length()
	for e: Array in [[10.4, 24.7, 1.0], [-13.2, 24.5, 1.0], [4.6, 28.0, 0.7]]:      # (the rocks in the shallows)
		put("beach_foam", Vector2(e[0], e[1]), 20.0, FOAM + LIFT * 2.0, {"look": 2, "size": [e[2], 1.0, 1.5 * float(e[2])]})


# --- the headland: a body of earth, lawn and paving on it, dark layered rock along its front, stone steps up it
func headland() -> void:
	var all := Rect2(-HALF, -HALF, HALF * 2, HALF * 2)
	var on := func(x, z): return south(x, z) < 0.0 and out(x, z) < 0.7
	paint("earth_rocky", 0.0, TOP, all, on, {"smooth": 1.0, "color": "#9a8f86"})
	paint("grass", TOP - 0.08, 0.13, all, func(x, z): return on.call(x, z) and not paved(x, z, -0.7) and Vector2(x, z).distance_to(LIGHTHOUSE) > 3.6 and not _under(x, z), {"color": "#f4eaa8", "smooth": 1.0})
	paint("crazy", TOP - 0.08, 0.16, all, func(x, z): return south(x, z) < -0.3 and paved(x, z), {"color": "#fff2df", "edge": 0.2, "smooth": 1.0, "wear": 1})
	var at := 2.0
	var stairs := []
	for s: Array in STEPS:
		stairs.append([_along(s[0]), s[1]])
	for i in stairs.size() + 1:
		var a: float = 1.0 if i == 0 else stairs[i - 1][0] + stairs[i - 1][1]
		var b: float = _length() - 1.0 if i == stairs.size() else stairs[i][0] - stairs[i][1]
		_rocks(a, b, i)
	for s: Array in stairs:
		_steps(s[0], s[1])
	for p: Vector2 in SCRAMBLES:
		_scramble(p)
	_brink()


# Is a spot under a bungalow? (No lawn there: its blades would come up through the floor.)
func _under(x: float, z: float) -> bool:
	for e: Array in [[Vector2(-17.6, -20.6), 28.0], [Vector2(14.8, -21.2), -30.0]]:
		var q: Vector2 = (Vector2(x, z) - (e[0] as Vector2)).rotated(deg_to_rad(e[1]))
		if absf(q.x) < 3.3 and absf(q.y) < 2.8:
			return true
	return false


func _length() -> float:
	var l := 0.0
	for i in front.size() - 1:
		l += front[i].distance_to(front[i + 1])
	return l


# How far along the front the spot nearest to p is.
func _along(p: Vector2) -> float:
	var l := 0.0
	var best := [1e9, 0.0]
	for i in front.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, front[i], front[i + 1])
		if p.distance_to(q) < best[0]:
			best = [p.distance_to(q), l + front[i].distance_to(q)]
		l += front[i].distance_to(front[i + 1])
	return best[1]


# [the spot so far along the front, which way it looks (out over the beach)]
func _spot(s: float) -> Array:
	for i in front.size() - 1:
		var d := front[i].distance_to(front[i + 1])
		if s <= d or i == front.size() - 2:
			var t := (front[i + 1] - front[i]) / d
			return [front[i] + t * s, Vector2(-t.y, t.x)]
		s -= d
	return []


func _yaw(n: Vector2) -> float:
	return rad_to_deg(atan2(n.x, n.y))


# Ledges side by side from a to b along the front, a hand over the lawn behind them; no two at the same height.
func _rocks(a: float, b: float, part: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 40 + part
	var n := maxi(1, ceili((b - a) / 4.2))
	for i in n:
		var wide := (b - a) / n
		var e := _spot(a + wide * (i + 0.5))
		var p: Vector2 = e[0]
		if out(p.x, p.y) > 3.4:
			continue
		var turn := dice.randf_range(-7.0, 7.0) if i > 0 and i < n - 1 else 0.0
		var forth := dice.randf_range(0.75, 1.55)
		var up := 0.075 + 0.019 * ((i * 3 + part) % 5)
		var k_x := snappedf((wide + (0.75 if n > 1 else 0.1)) / 5.0, 0.001)
		var c: Vector2 = p + e[1] * (forth - 1.75)
		put("slab_ledge_mid", c, _yaw(e[1]) + turn, TOP + up - 1.8 * 1.2, {"look": 1, "size": [k_x, 1.2, 1.0]})
		ledges.append([c, _yaw(e[1]) + turn, TOP + up, 5.0 * k_x])
		k.take(p.x + e[1].x * 0.2, p.y + e[1].y * 0.2, wide, 3.4, _yaw(e[1]), "the rock")


# Two flat rocks before the face, one higher than the other: two hops, then the lawn.
func _scramble(at: Vector2) -> void:
	var e := _spot(_along(at))
	var t := Vector2(e[1].y, -e[1].x)
	put("slab_ledge_low", e[0] + e[1] * 1.95 + t * 0.95, _yaw(e[1]) + 5.0, SAND + 1.42 - 0.9 * 1.7, {"look": 1, "size": [0.44, 1.7, 0.52]})
	put("slab_ledge_low", e[0] + e[1] * 2.5 - t * 0.95, _yaw(e[1]) - 7.0, SAND + 0.72 - 0.9, {"look": 1, "size": [0.46, 1.0, 0.56]})
	k.take(e[0].x + e[1].x * 2.0, e[0].y + e[1].y * 2.0, 4.6, 3.0, _yaw(e[1]), "rocks to climb")


func _steps(s: float, half: float) -> void:
	var e := _spot(s)
	var rise := (PAVED - SAND) / RISERS
	for j in range(1, RISERS + 1):
		var far := 0.55 + 0.42 * (RISERS - j)
		var back := -1.5 if j == RISERS else 0.2 + 0.42 * (RISERS - j - 1)
		var c: Vector2 = e[0] + e[1] * (far + back) * 0.5
		k.g(["cobbles", "paving", "crazy"][STEPS.find_custom(func(q): return q[1] == half)], c.x, c.y, half * 2.0 + 0.3 + 0.14 * (RISERS - j), far - back, {"y": 0.3, "thick": SAND + rise * j - 0.3 + (0.012 if j == RISERS else 0.0), "yaw": _yaw(e[1]), "color": "#e6dccd", "wear": 1})
	var m: Vector2 = e[0] + e[1] * 1.4
	k.take(m.x, m.y, half * 2.0 + 1.0, 6.4, _yaw(e[1]), "steps")


# Past the wall in the north: the same rock, its top a lip along the lawn, going down into the sea.
func _brink() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	var a := 186.0
	var i := 0
	while a < 330.0:
		var r := shore(deg_to_rad(a))
		var p := Vector2.from_angle(deg_to_rad(a)) * (r + 1.5 + dice.randf_range(-0.3, 0.3))
		if south(p.x, p.y) < 1.0:
			var high := i % 5 == 3
			put("slab_ledge_high" if high else "slab_ledge_mid", p, 90.0 - a + dice.randf_range(-8.0, 8.0), (TOP + 0.7 - 3.4) if high else (TOP + [0.12, 0.3, 0.2, 0.0, 0.24][i % 5] - 2.16), {"look": 1, "size": [1.0, 1.0 if high else 1.2, 1.0]})
		a += 7.6
		i += 1


func buildings() -> void:
	k.b("resort_hotel", HOTEL.x, HOTEL.y, 0, {"look": 0, "loose": true})
	k.take(HOTEL.x, HOTEL.y, 15.0, 13.4, 0.0, "hotel")
	k.take(HOTEL.x, HOTEL.y + 5.8, 3.0, 4.6, 0.0, "the hotel's door")
	k.b("resort_pool", POOL.x, POOL.y, 0, {"look": 0, "loose": true})
	k.take(POOL.x, POOL.y, 11.6, 7.0, 0.0, "pool")
	# over the rim from the south-west, square to it: past the bars at the west end by 0.3 m, its front feet on the paving, its end over the water
	k.b("slide", POOL.x - 6.64, POOL.y + 2.05, 119.5, {"look": 1, "loose": true})
	k.take(POOL.x - 6.35, POOL.y + 1.89, 4.6, 1.8, 29.5, "slide")
	k.b("cottage", -17.6, -20.6, 28, {"look": 2, "pad": 0.0})
	k.b("cottage", 14.8, -21.2, -30, {"look": 1, "pad": 0.0})
	k.b("lighthouse", LIGHTHOUSE.x, LIGHTHOUSE.y, 67, {"look": 1, "loose": true})
	k.take(LIGHTHOUSE.x, LIGHTHOUSE.y, 10.0, 9.0, 0.0, "lighthouse")
	k.b("shop", SHOP.x, SHOP.y, 90, {"look": 2, "sign": "Soulvenirs"})
	k.b("beach_bar", BAR.x, BAR.y, -90, {"look": 0, "loose": true})      # (on the paving, which goes on round it)
	k.take(BAR.x, BAR.y, 6.6, 8.6, 0.0, "bar")
	k.b("outhouse", 8.6, -20.6, 8, {"look": 2, "pad": 0.1})
	k.b("outhouse", 8.4, -23.4, -6, {"look": 1, "pad": 0.1})


const DECK := 1.26              # the jetty's boards over the water: a crouched demon fits under them
const STAGE_TOP := DECK

func bay() -> void:
	# up from the sand in two low steps, out over the water, a wide landing stage, the head with its lamp and its steps down
	put("beach_jetty", Vector2(STAGE.x, 14.0), 0, SAND + 0.28 - 1.0)
	put("beach_jetty", Vector2(STAGE.x, 18.0), 0, DECK - 1.0)
	put("beach_jetty_end", Vector2(STAGE.x, 22.0), 180, DECK - 1.0)
	put("beach_jetty_end", Vector2(STAGE.x, 26.0), 0, DECK - 1.0)
	k.take(STAGE.x, 16.0, 3.0, 8.4, 0.0, "jetty")
	k.take(STAGE.x, 24.0, 5.6, 8.4, 0.0, "landing stage")
	k.b("resort_sign", 3.0, 13.2, -8, {"look": 0})
	k.b("lifeguard_tower", 7.2, 17.6, -16, {"look": 0})
	# boats: two little ones on the sand, which one can become; two big ones afloat (a prop would stand on top of this sea, not in it)
	k.prop("rowboat_red", -7.4, 16.8, 338)
	k.prop("rowboat_wood", 11.6, 18.8, 12)
	put("rowing_boat", Vector2(1.6, 19.4), 172, SEA - 0.1, {"look": 1})
	put("rowing_boat", Vector2(-9.0, 25.0), 60, SEA - 0.1, {"look": 2})
	# rocks in the shallows
	for e: Array in [["E", 9.6, 25.0, 40.0], ["C", 11.6, 24.2, 150.0], ["A", -13.8, 24.0, 80.0], ["D", -12.4, 25.0, 10.0], ["B", 4.6, 28.0, 200.0]]:
		k.m("medieval/rock_single_" + e[0], e[1], e[2], e[3], {"loose": true, "y": -0.1 if floor_y(e[1], e[2]) > SEA else -0.05})
		k.take(e[1], e[2], 2.0, 2.0, 0.0, "rock")


# Three easy rows under the rock, most of them red and white: a pair of loungers under each, or towels and a cooler.
const ROWS := [[-12.4, 0.2, 0], [-8.1, 0.7, 0], [-3.7, 0.5, 0], [0.7, 0.9, 0], [-14.8, 5.0, 0], [-10.2, 5.5, 1], [-5.8, 5.0, 0], [-1.3, 5.6, 0], [3.2, 5.2, 0], [-12.6, 10.2, 0], [-7.6, 10.0, 0], [-3.0, 10.6, 2], [1.8, 10.0, 0]]

func parasols() -> void:
	for i in ROWS.size():
		var e: Array = ROWS[i]
		var p := Vector2(e[0], e[1])
		k.b("beach_parasol", p.x, p.y, i * 37 % 45, {"look": e[2], "loose": true})
		k.take(p.x, p.y, 0.5, 0.5, 0.0, "parasol")
		var turn := float([-8, 6, 0, 10, -4, 8, -12][i % 7])
		for s: float in [-1.0, 1.0]:
			if absf(p.x + s * 1.1 - STAGE.x) < 2.2 and p.y > 10.0:      # (the jetty)
				continue
			if i % 2 == 1 and s > 0.0:      # (one of the pair is away)
				continue
			var q := p + Vector2(1.02 * s, 0.25 + 0.2 * s * (i % 3 - 1)).rotated(-deg_to_rad(turn))
			k.prop("beach_lounger", q.x, q.y, fposmod(turn + 5.0 * s, 360.0))
		if i % 3 == 1 or i == 2:
			continue
		var b := p + Vector2(0, 1.05 if i % 2 else -0.95).rotated(-deg_to_rad(turn))
		k.prop(["beach_towels", "beach_cooler", "beach_basket", "beach_towels", "beach_cooler", "beach_ring", "beach_basket"][i % 7], b.x, b.y, turn + 20.0 * (i % 3))


func party() -> void:
	var c := PARTY
	k.b("dance_floor", c.x, c.y, 0, {"look": 0, "loose": true})
	k.take(c.x, c.y, 6.6, 6.6, 0.0, "dance floor")
	for s: float in [-1.0, 1.0]:
		k.b("disco_ball_stand", c.x + 4.3 * s, c.y - 3.4, 0, {"look": 2})
	for e: Array in [["band_synth", -0.6, -4.5, 0], ["band_bassdrum", 1.3, -4.6, 0], ["band_snare", 2.4, -4.3, 0], ["band_guitar", -2.1, -4.4, 0], ["band_trumpet", -3.0, -4.6, 40],
			["party_disco_ball", 3.4, -4.6, 0], ["fire_extinguisher", -5.0, 1.6, 0], ["rocket_palm", 4.8, 4.9, 0], ["rocket_big", -5.4, -1.4, 0]]:
		k.prop(e[0], c.x + e[1], c.y + e[2], e[3])
	# foam, heaped along two sides and over a corner of the floor
	for e: Array in [[-3.9, 3.0, 5.2, 3.2, 0.6, 35], [3.0, 4.3, 5.6, 2.6, 0.55, -12], [-4.8, -0.8, 3.6, 2.0, 0.5, 95], [-0.4, 4.9, 4.2, 2.4, 0.55, 5], [1.7, 1.7, 3.0, 2.2, 0.35, 60], [4.9, 1.6, 2.6, 1.6, 0.45, 80]]:
		k.g("foam_suds", c.x + e[0], c.y + e[1], e[2], e[3], {"y": SAND + 0.08 + (0.1 if absf(e[0]) < 2.0 and e[1] < 3.0 else 0.0), "thick": e[4], "yaw": e[5]})
	k.fx("bubbles", c.x - 3, SAND + 0.3, c.y + 3, {"scale": 2.0, "amount": 2.0})
	k.fx("bubbles", c.x + 3, SAND + 0.3, c.y + 3.4, {"scale": 2.0, "amount": 2.0})
	k.fx("notes", c.x, SAND + 1.0, c.y - 4.5)


func tub() -> void:
	var box := Rect2(TUB - Vector2(8, 8), Vector2(16, 16))
	# (no blending into the sand: that breaks the edge up into hard-edged scraps of sand, some well inside the cinders)
	paint("hell_cinders", SAND - 0.05, 0.11, box, func(x, z): return Vector2(x, z).distance_to(TUB) < 5.9 + noise.get_noise_2d(x * 2.4, z * 2.4) + 0.7 * noise.get_noise_2d(x * 7.0, z * 7.0) and out(x, z) < -0.8 and south(x, z) > 0.0, {"blend": false, "smooth": 1.0}, 0.25)
	# (its top a hair over the cinders: only the top of lava is drawn, and standing 42 cm high it hung in the air where no rock hid its edge. Ted, Dec 31)
	paint("lava_pool", SAND - 0.336, 0.42, box, func(x, z): return Vector2(x, z).distance_to(TUB) < 3.0, {"smooth": 1.0})
	for i in 7:
		var a := deg_to_rad(180.0 + 45.0 * (i + 1))
		var p := TUB + Vector2.from_angle(a) * 3.7
		k.b("slab_mound_small", p.x, p.y, 90.0 - rad_to_deg(a), {"look": 0, "loose": true, "size": [1.05, 0.95, 0.85]})
	k.take(TUB.x, TUB.y, 8.6, 8.6, 0.0, "hot tub")
	k.b("stone_pillar_leaning", TUB.x + 4.4, TUB.y - 5.0, 200, {"look": 0, "scale": 0.62, "loose": true})
	k.b("flame_grass", TUB.x - 3.6, TUB.y + 4.6, 20, {"look": 0, "loose": true})
	k.b("flame_grass", TUB.x - 4.6, TUB.y - 4.0, 70, {"look": 0, "loose": true})
	k.b("hell_brazier", TUB.x - 4.7, TUB.y + 2.3, 90, {"loose": true})
	k.b("hell_brazier", TUB.x - 4.7, TUB.y - 2.3, 90, {"loose": true})
	k.take(TUB.x - 4.7, TUB.y + 2.3, 1.2, 1.2, 0.0, "brazier")
	k.take(TUB.x - 4.7, TUB.y - 2.3, 1.2, 1.2, 0.0, "brazier")
	k.fx("steam", TUB.x, SAND + 0.2, TUB.y, {"scale": 2.5, "amount": 1.5})
	k.fx("embers", TUB.x, SAND + 0.1, TUB.y, {"scale": 1.5})
	k.light(TUB.x, SAND + 1.2, TUB.y, "#ff7a2a", 7.0, 2.0)
	k.prop("snowman", TUB.x - 5.3, TUB.y - 0.2, 88)      # (he was told it was a spa)


func green() -> void:
	# palms: [x, z, size]. Their coconuts hang loose in a game
	for e: Array in [[-12.6, -13.4, 1.1], [6.4, -19.4, 1.0], [10.4, -8.0, 1.05], [-20.8, -14.8, 1.05], [-29.4, -5.6, 1.0], [-9.4, -28.4, 1.1], [20.8, -20.0, 1.1], [-24.6, -19.4, 1.0], [19.6, -16.9, 0.9],
			[-18.2, 0.6, 1.0], [-28.6, 14.2, 1.1], [-17.6, 11.6, 0.95], [16.6, 12.6, 1.05], [25.4, 13.4, 1.1], [8.4, 11.9, 0.9], [15.4, 24.0, 1.0], [29.4, -0.6, 0.95], [18.4, -3.2, 0.85], [-22.6, 20.0, 1.0]]:
		k.take(e[0], e[1], 1.2, 1.2, 0.0, "palm")
		k.b("palm", e[0], e[1], k.rng.randi() % 360, {"scale": e[2], "loose": true})
	# green over the rock's edge, and in the corners between its blocks
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var kinds := ["fern", "bush", "fern", "bush_flowering", "fern", "bush", "flowers_wild"]
	for i in ledges.size():
		var l: Array = ledges[i]
		var n := Vector2(sin(deg_to_rad(l[1])), cos(deg_to_rad(l[1])))
		var t := Vector2(n.y, -n.x)
		var c: Vector2 = l[0]
		for j in 4:
			var q: Vector2 = c + t * float(l[3]) * ([-0.44, -0.16, 0.13, 0.4][j] + dice.randf_range(-0.05, 0.05)) + n * dice.randf_range(1.15, 1.6)
			var kind: String = kinds[(i * 3 + j * 2) % kinds.size()]
			var y := float(l[2]) - (0.28 if kind.begins_with("bush") else 0.05)
			put(kind, q, dice.randi_range(0, 359), y, {"scale": snappedf(dice.randf_range(1.0, 1.45), 0.01)})
		if i % 2 == 0 and not SCRAMBLES.any(func(q): return q.distance_to(c) < 3.6):      # (and down its face)
			var h := c + t * float(l[3]) * dice.randf_range(-0.3, 0.3) + n * 1.72
			put("bush" if i % 4 else "bush_flowering", h, dice.randi_range(0, 359), float(l[2]) - dice.randf_range(0.8, 1.15), {"scale": snappedf(dice.randf_range(0.8, 1.05), 0.01)})
		# at its foot: a stone or two, ferns
		var f := c + t * float(l[3]) * 0.5 + n * 1.95
		var free := not SCRAMBLES.any(func(q): return q.distance_to(f) < 4.2)
		if free and out(f.x, f.y) < -0.5 and not STEPS.any(func(s): return f.distance_to(s[0]) < float(s[1]) + 1.9):
			if i % 2:
				k.m("medieval/rock_single_" + "BDCEA"[i % 5], f.x, f.y, dice.randi_range(0, 359), {"loose": true, "y": -0.1, "scale": snappedf(dice.randf_range(0.7, 1.0), 0.01)})
			else:
				k.b("slab_mound_small", f.x, f.y, _yaw(n) + 20.0, {"look": 1, "loose": true, "size": [0.62, 0.8, 0.5]})
			k.take(f.x, f.y, 1.7, 1.5, l[1], "stones")
			var g := f - t * 1.2 + n * 0.3
			k.b("fern", g.x, g.y, dice.randi_range(0, 359), {"loose": true, "scale": 1.2})
	# drifts on the lawns
	for i in 60:
		var a: float = k.rng.randf() * TAU
		var r: float = k.rng.randf_range(8.0, 31.0)
		var p := Vector2.from_angle(a) * r
		if south(p.x, p.y) < -2.8 and out(p.x, p.y) < -0.6 and not paved(p.x, p.y, 0.5) and k.room_at(p.x, p.y) > 0.8:
			k.b(["bush_flowering", "bush", "fern", "flowers_wild", "bush_flowering", "flowers_tulips"][i % 6], p.x, p.y, i * 50, {"pad": 0.1})


# Something to hide as at a height of its own.
func up(id: String, p: Vector2, yaw: float, y: float) -> void:
	k.prop(id, p.x, p.y, yaw, snappedf(y - k.floor_at(p.x, p.y), 0.001))


# The same inside a building: its place in the building's own metres.
func within(at: Vector2, turned: float, base: float, list: Array) -> void:
	for e: Array in list:
		var q := at + Vector2(e[1], e[2]).rotated(-deg_to_rad(turned))
		up(e[0], q, fposmod(float(e[3]) + turned, 360.0), base + float(e[4]))


func lot(list: Array) -> void:
	for e: Array in list:
		k.prop(e[0], e[1], e[2], e[3] if e.size() > 3 else -1.0)


func things() -> void:
	# --- the landing stage: luggage that came with the boat, and what floats round it
	for e: Array in [["dungeon/trunk_large_A", -3.35, 24.9, 80], ["dungeon/trunk_medium_C", -3.7, 26.6, 100], ["med_rope", -2.3, 17.8, 0], ["barrel", -0.2, 24.6, 0]]:
		up(e[0], Vector2(e[1], e[2]), e[3], DECK)
	lot([["beach_ring", -6.9, 23.4], ["sport_beachball", 6.6, 23.4], ["sarge_penguin", -6.4, 19.2, 150]])
	# --- the beach by the bay
	lot([["med_bucket", 6.6, 15.4], ["yard_umbrella_yellow", -5.2, 13.4], ["city/bench", 6.8, 13.6, 170],
			["sandbox_sandcastle", -5.2, 16.0], ["sandbox_pail", -4.2, 16.4], ["sport_beachball", 0.2, 13.0], ["trash_can", 4.6, 2.2]])
	# --- the surf corner and the net in the southwest
	k.b("volley_net", -15.6, 15.4, 4, {"look": 2, "pad": 0.0})
	k.b("surf_rack", -25.8, 14.8, 62, {"look": 0, "pad": 0.1})
	k.b("surf_rack", -21.6, 18.4, 168, {"look": 1, "pad": 0.1})
	k.b("sand_pile", -18.6, 21.4, 40, {"look": 1, "size": [0.6, 0.7, 0.6]})
	lot([["beach_surfboard", -24.4, 13.4, 40], ["beach_surfboard", -23.4, 17.6, 200], ["beach_surfboard", -19.6, 17.9, 160], ["beach_surfboard", -27.0, 13.0, 90], ["yard_umbrella_rainbow", -23.6, 15.4], ["yard_chair_blue", -22.6, 16.0, 60],
			["yard_chair_red", -22.4, 14.2, 100], ["beach_towels", -24.6, 16.2], ["sport_volleyball_color", -15.2, 13.2], ["yard_umbrella_blue", -13.2, 12.6],
			["yard_chair_white", -12.0, 12.4, 200], ["sandbox_sandcastle", -15.4, 19.6], ["sandbox_dump_truck", -14.4, 20.4], ["sandbox_excavator", -18.8, 19.8],
			])
	# --- the gift shop: its front, its back door, the lane under the rock
	lot([["med_stall", -17.9, 8.8, 90], ["sport_bicycle", -18.2, 3.6, 95], ["sport_tricycle", -17.6, 5.6, 60], ["plush_raccoon", -18.9, 10.6, 90], ["yard_birdhouse_cottage", -19.0, 12.0, 90], 
			["city/box_A", -29.6, 1.9], ["wheelie_bin", -29.8, 9.2, 270], ["pteranodon_jessique", -21.6, 12.8, 150]])
	k.fill("gift shop", 4, ["beach_basket", "party_disco_ball", "yard_birdhouse_cedar", "flower_vase_roses"], self, 0.95, 1.6)
	within(SHOP, 90.0, SAND, [["sandbox_sandcastle", -1.5, 0.73, 0, 1.02], ["sarge_penguin", 1.2, 0.73, 0, 1.02], ["plush_raccoon", -1.55, 2.4, 0, 1.02], ["sport_beachball", 1.2, 2.4, 0, 1.02], ["beach_ring", 2.9, -2.6, 0, 0.15], ["beach_surfboard", 3.1, 1.9, 270, 0.15]])
	# --- the bar: barrels for tables out front, stores behind
	lot([["dungeon/barrel_large", 18.7, 9.0, 0], ["dungeon/stool", 17.55, 8.6], ["dungeon/stool", 19.0, 10.25], ["restaurant/menu", 19.5, 7.2, 270], ["restaurant/table_round_A_small", 19.2, 2.0, 0], ["restaurant/chair_stool", 18.1, 2.3], ["restaurant/chair_stool", 19.1, 3.2],
			["med_casks", 21.4, -0.4, 180], ["dungeon/keg", 23.2, 12.0, 0], ["wheelie_bin", 29.3, 4.4, 90], ["restaurant/crate_tomatoes", 29.4, 8.3, 90], 
			])
	# (its own spots: on the counter, on and in the cupboards, under the counter, by the rails; the ways round the counter stay free)
	within(BAR, -90.0, SAND + 0.09, [["med_tankard", -1.75, -0.06, 0, 1.07], ["dungeon/bottle_A_green", -1.0, -0.06, 0, 1.07], ["restaurant/jar_A_medium", 0.15, -0.06, 0, 1.07], ["dungeon/bottle_B_brown", 1.72, -0.06, 0, 1.07],
			["dungeon/bottle_A_labeled_brown", -0.66, -0.15, 180, 0.155], ["restaurant/jar_A_small", -2.18, -0.8, 90, 1.07], ["restaurant/jar_C_small", 3.35, -1.95, 0, 0.07], ["restaurant/jar_C_medium", -3.35, -1.95, 0, 0.07],
			["restaurant/chair_stool", -1.5, 0.95, 0, 0.07], ["restaurant/chair_stool", -0.2, 0.95, 0, 0.07], ["dungeon/stool", 1.2, 0.95, 0, 0.07], ["dungeon/barrel_small", 3.3, 0.7, 0, 0.07], ["beach_basket", -3.3, 0.7, 0, 0.07]])
	# --- round the lava: towels for the spa
	lot([["beach_towels", 20.0, -1.0, 90], ["halloween/skull_candle", 16.7, -2.6], ["med_cauldron", 26.6, -14.2]])
	k.b("sign_demons", 18.0, -1.6, -60, {"look": 0})
	k.b("sign_noparking", 13.2, 15.0, -10, {"look": 0})
	put("sign_deadend", Vector2(-3.9, 27.6), 176, DECK, {"look": 0})
	# --- the camp: two tents, a fire, a merry-go-round
	k.m("medieval/tent", 18.0, 16.6, 200)
	k.m("medieval/tent", 23.2, 15.6, 225)
	k.b("firepit_stone", 18.6, 21.2, 0, {"look": 1})
	k.b("merry_go_round", 23.2, 20.4, 0, {"look": 0})
	lot([["rocking_chair", 16.8, 21.4, 95], ["rocking_chair", 17.6, 22.8, 150], ["dungeon/trunk_medium_B", 20.2, 22.4], ["band_lute", 19.8, 23.6], ["halloween/lantern_standing", 16.6, 19.2], ["dungeon/chest_gold", 13.4, 22.4, 140],
			["pteranodon_father_sky", 26.4, 19.6, 230]])
	# --- the hotel: the lobby, the terrace over it, the pool
	within(HOTEL, 0.0, PAVED, [["dungeon/trunk_large_B", 2.6, 1.9, 30, 0.3], ["dungeon/trunk_small_C", 1.7, 2.6, 80, 0.3], ["med_handcart", -3.0, -1.9, 60, 0.3], 
			["sarge_penguin", 0.6, -2.35, 0, 1.37], ["flower_vase_roses", -1.1, -2.6, 0, 1.37], ["books", 3.86, 3.02, 230, 1.3], ["flower_vase_roses", -3.3, 3.8, 0, 1.28],
			["beach_lounger", 4.5, -0.6, 0, 3.6], ["restaurant/table_round_A_small", -4.5, -0.9, 0, 3.6], ["furniture/chair_B", -4.5, 0.4, 180, 3.6], ["flower_pot_geraniums", 4.2, 2.6, 0, 3.6], ["yard_umbrella_yellow", -2.6, -4.3, 0, 3.6]])
	k.b("beach_parasol", 5.6, -13.4, 10, {"look": 1, "loose": true})
	k.take(5.6, -13.4, 0.5, 0.5, 0.0, "parasol")
	lot([["beach_lounger", 4.6, -13.2, 350], ["beach_lounger", 6.6, -13.0, 8], ["beach_towels", 5.7, -14.6], ["beach_ring", 3.8, -9.4], ["restaurant/table_round_A_small", 7.0, -9.2, 0], ["furniture/chair_B", 7.0, -10.3, 0], ["flower_pot_geraniums", 0.6, -15.4, 0], ["flower_pot_geraniums", 3.6, -16.4, 0],
			["yard_umbrella_red", -9.8, -14.4, 0], ["bench", -7.6, -6.8, 180]])
	# --- the west lawn, the lighthouse, the bungalow there
	var lh := floor_y(LIGHTHOUSE.x, LIGHTHOUSE.y)
	within(LIGHTHOUSE, 67.0, lh, [["barrel", -3.05, 0.6, 0, 0.9], ["med_rope", 3.1, 0.6, 0, 0.9], ["crate", 0.6, -3.0, 0, 0.9], ["dungeon/stool", 0.0, -2.45, 0, 12.9]])
	lot([["dungeon/chest", -30.6, -8.2, 60], ["pokey_cactus", -19.4, -11.6], ["rocking_chair", -13.2, -17.8, 40], ["flower_bucket_tulips", -18.6, -15.4], 
			["city/bench", -18.6, -8.0, 180]])
	within(Vector2(-17.6, -20.6), 28.0, floor_y(-17.6, -20.6), [["dungeon/trunk_medium_A", -2.3, -1.7, 20, 0.15], ["beach_towels", 1.9, 1.9, 0, 0.15], ["furniture/chair_A", -0.9, -0.6, 160, 0.15]])
	k.fill("bungalow west", 3, ["furniture/lamp_standing", "rocking_chair", "beach_surfboard"], self, 0.1, 0.25)
	# --- the lawn behind the hotel and the east one
	lot([["dungeon/barrel_small", -5.6, -30.8], ["beach_towels", -2.8, -30.9], ["bench", 2.6, -30.7, 0], ["dungeon/trunk_large_C", 5.4, -24.4, 90], 
			["flower_bucket_tulips", 13.8, -16.0], ["rocking_chair", 21.6, -21.8, 130], ["rocking_chair", 22.6, -20.6, 130], ["city/bench", 18.6, -18.6, 30], ["honey_pot", 16.4, -26.0],
			["sport_bicycle", 11.2, -14.4, 20]])
	within(Vector2(14.8, -21.2), -30.0, floor_y(14.8, -21.2), [["dungeon/trunk_medium_C", -2.2, -1.6, 30, 0.15], ["beach_basket", 2.0, 1.8, 0, 0.15]])
	k.fill("bungalow east", 4, ["furniture/table_small", "furniture/chair_B", "band_guitar", "dungeon/trunk_small_B"], self, 0.1, 0.25)
