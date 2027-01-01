# No Refunds: hell's traveling funfair at dusk, 65 x 65 m, outdoors. The rides are real, the prizes are not. Writes the map file;
# "-- --ship" writes maps/no_refunds.json, "--rough" leaves the clutter out (shapes and light only):
#   Godot --headless -s res://tools/new_maps/no_refunds.gd -- --ship
# North is -z. The gate is in the south, grown shut: nobody has ever left. The angels start inside it, with a view over the rope maze
# of The Line and its shut kiosk ("BACK IN 5 MINUTES") to the carousel, and the big wheel behind. West, from north to south: three
# tents grown together, the food row, the talent stage. East: the staff's wagons (the demons start behind them), the prize booths with
# the bell and hammer game, the junk corner. The shrine is where tents, food, wheel and carousel meet.
# Ways through: WHITE rope and arrows are for both teams, crouching (three flaps in the tents, the crawl under the stage, the crates in
# the junk corner); BLACK edges are for demons only (four seams in the canvas, the lanes behind the counters).
# Links: 1 the fireworks (lever behind the wheel), 2 the stage's lights, 3 the bell and hammer.
# What is on a booth's shelf is a real loose prop, always. Every number is a first guess.
extends SceneTree

const HALF := 32.5
const HEDGE := 30.9               # its inner face
const HEDGE_TALL := 3.4
const DIRT := 0.03                # tops
const SAWDUST := 0.05
const TURF := 0.06
const PLAZA := 0.08
const PLAZA_R := 8.6

# stall and stage, in their own metres (funfair_stands.gd, funfair_canvas.gd)
const COUNTER := 1.02
const LOW_SHELF := 1.12
const TOP_SHELF := 1.76
const BENCH := 0.92
const DECK := 1.50
const PICNIC := 0.785
const TABLE := 0.780

const TENTS := [[-24.5, -23.5, 1], [-15.5, -23.5, 0], [-24.5, -14.5, 3]]   # [x, z, its colors]: the menagerie, the ring, the fortune teller

const WARM := "#ffb765"
const PINK := "#ff62b0"
const EMBER := "#ff7a35"
const VIOLET := "#a46bff"

var k: RefCounted
var noise := FastNoiseLite.new()
var rough := false
var o := Vector2.ZERO             # where a corner's things are measured from, and which way it looks (its own +z)
var oy := 0.0


func _initialize() -> void:
	_go.call_deferred()


# ---------------------------------------------------------------- the lie of the land

# The trodden ways: [from, to, half as wide]
const WAYS := [
	[Vector2(0, 30), Vector2(0, 23), 3.6],
	[Vector2(0, 25), Vector2(-8.6, 22.4), 1.8], [Vector2(-8.6, 22.4), Vector2(-9.0, 9.0), 1.8], [Vector2(-9.0, 9.0), Vector2(-9.4, -9.4), 1.9], [Vector2(-9.4, -9.4), Vector2(-9.0, -29.0), 1.4],
	[Vector2(0, 25), Vector2(8.6, 22.4), 1.8], [Vector2(8.6, 22.4), Vector2(9.4, 9.0), 1.8], [Vector2(9.4, 9.0), Vector2(9.8, -9.4), 1.9], [Vector2(9.8, -9.4), Vector2(10.6, -28.0), 1.4],
	[Vector2(-9.4, -10.4), Vector2(9.8, -10.4), 1.6], [Vector2(-9.0, 10.0), Vector2(9.4, 10.0), 1.5],
	[Vector2(-9.4, -9.0), Vector2(-29.0, -9.0), 1.0], [Vector2(-7.0, -13.8), Vector2(9.5, -13.8), 2.3], [Vector2(-9.0, -26.8), Vector2(10.6, -26.8), 1.7],
	[Vector2(-15.5, -19.0), Vector2(-15.5, -9.0), 1.6], [Vector2(-9.2, -23.5), Vector2(-11.0, -23.5), 1.3],   # the tents' doors
	[Vector2(-23.6, -7.0), Vector2(-23.6, 8.2), 1.9], [Vector2(-18.0, -4.0), Vector2(-18.0, 4.6), 4.6], [Vector2(-9.2, 0.0), Vector2(-20.0, 0.0), 1.6],   # food
	[Vector2(13.0, -8.4), Vector2(13.0, 8.4), 1.7], [Vector2(24.0, -8.0), Vector2(24.0, 8.4), 1.7], [Vector2(9.8, -8.4), Vector2(27.0, -8.4), 1.6], [Vector2(9.4, 8.6), Vector2(26.0, 8.6), 1.6],   # prizes
	[Vector2(-9.0, 17.6), Vector2(-20.0, 19.4), 1.6], [Vector2(-19.6, 17.0), Vector2(-19.6, 22.6), 3.4], [Vector2(-22.0, 13.4), Vector2(-24.0, 9.0), 1.2],   # the stage
	[Vector2(9.0, 17.0), Vector2(20.0, 18.4), 1.5], [Vector2(20.0, 18.4), Vector2(25.0, 9.0), 1.3], [Vector2(20.0, 18.4), Vector2(22.4, 27.0), 1.3],   # the junk
	[Vector2(10.4, -17.4), Vector2(18.0, -16.0), 1.4], [Vector2(18.0, -16.0), Vector2(25.0, -21.5), 1.8], [Vector2(25.0, -21.5), Vector2(25.5, -27.0), 2.2], [Vector2(18.0, -16.0), Vector2(24.0, -8.6), 1.3]]   # the staff


func way(x: float, z: float) -> float:   # metres off the trodden ways (less than 0: on one)
	var p := Vector2(x, z)
	var best := 99.0
	for w: Array in WAYS:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])) - w[2])
	best = minf(best, maxf(absf(x) - 6.6, absf(z - 17.0) - 6.6))   # The Line: bare earth under all those feet
	return best + 0.55 * noise.get_noise_2d(x * 9.0, z * 9.0)


func in_tent(x: float, z: float, more := 0.0) -> bool:
	for t: Array in TENTS:
		if absf(x - t[0]) < 4.5 + more and absf(z - t[1]) < 4.5 + more:
			return true
	return false


func sawdust(x: float, z: float) -> bool:
	return way(x, z) < 0.0 or in_tent(x, z)


func turf(x: float, z: float) -> bool:
	if in_tent(x, z, 0.25) or Vector2(x, z).length() < PLAZA_R + 0.4 or wheel_pad(x, z, 0.3):
		return false
	return way(x, z) > 0.15 + 0.45 * absf(noise.get_noise_2d(x * 4.0 + 90.0, z * 4.0))


func wheel_pad(x: float, z: float, more := 0.0) -> bool:
	return absf(x - 1.0) < 8.4 + more and absf(z + 20.0) < 3.8 + more


func high(x: float, z: float) -> float:   # as it is laid: half-metre cells, no turf in the middle of the nine
	if Vector2(x, z).length() < PLAZA_R:
		return PLAZA
	if wheel_pad(x, z):
		return SAWDUST + 0.01
	var c := Vector2(floorf(x * 2.0) * 0.5 + 0.25, floorf(z * 2.0) * 0.5 + 0.25)
	if turf(c.x, c.y) and maxf(absf(c.x), absf(c.y)) < 31.0 and not (c.x > -8.5 and c.x < 9.0 and c.y > -9.0 and c.y < 9.5):
		return TURF
	return SAWDUST if sawdust(c.x, c.y) else DIRT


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
	k.g("red_earth", 0, 0, 65, 65, {"y": DIRT - 0.12, "thick": 0.12})
	paint("bark_chips", SAWDUST - 0.12, 0.12, Rect2(-32, -32, 64, 64), sawdust, {"smooth": 1.0})
	# withered grass, an island of it to every corner of the fair; every second one runs in under its neighbours' edges
	var xs := [-31.0, -9.0, 9.5, 31.0]
	var zs := [-31.0, -9.5, 10.0, 31.0]
	for i in 3:
		for j in 3:
			if i == 1 and j == 1:
				continue
			var odd := (i + j) % 2 == 1
			var more := 0.5 if odd else 0.0
			paint("grass", TURF - (0.125 if odd else 0.12), 0.12, Rect2(xs[i] - more, zs[j] - more, xs[i + 1] - xs[i] + more * 2.0, zs[j + 1] - zs[j] + more * 2.0),
					turf, {"smooth": 1.0, "grow": [12, 11, 13, 10, 11, 12, 13, 11, 12][i * 3 + j], "color": "#ff9fb4"})
	k.g("cobbles", 0, 0, PLAZA_R * 2.0, PLAZA_R * 2.0, {"y": PLAZA - 0.12, "thick": 0.12, "round": 100, "color": "#c79aa6"})
	k.g("hell_cinders", 1.0, -20.0, 16.8, 7.6, {"y": SAWDUST - 0.11, "thick": 0.12, "round": 25})


func _edges() -> void:
	var c := (HEDGE + HALF + 0.7) * 0.5
	var deep := HALF + 0.7 - HEDGE
	# (one height all round, Ted, Dec 31: three heights read as a mistake. The two sides fit in between the other two, so no corner is there twice)
	var inside := HEDGE * 2.0 / 3.0
	for i in 3:
		for s: float in [-1.0, 1.0]:
			k.g("hedge_tall_thorn", 22.2 * (i - 1), c * s, 22.2, deep, {"thick": HEDGE_TALL, "yaw": 90.0 + 90.0 * s})
			k.g("hedge_tall_thorn", c * s, inside * (i - 1), inside, deep, {"thick": HEDGE_TALL, "yaw": 180.0 + 90.0 * s})


# ---------------------------------------------------------------- hands

func home(x: float, z: float, yaw := 0.0) -> void:
	o = Vector2(x, z)
	oy = yaw


func w(x: float, z: float) -> Vector2:
	return o + Vector2(x, z).rotated(-deg_to_rad(oy))


# On something (y over 0) a thing stands as high as that something's own floor is, not the floor under itself.
func p(id: String, x: float, z: float, yaw := 0.0, y := 0.0, more := {}) -> void:
	if rough:
		return
	var q := w(x, z)
	k.prop(id, q.x, q.y, fposmod(oy + yaw, 360.0), y + (high(o.x, o.y) - high(q.x, q.y) + 0.004 if y > 0.0 else 0.0), more)


func b(kind: String, x: float, z: float, yaw := 0.0, more := {}) -> void:
	var q := w(x, z)
	k.b(kind, q.x, q.y, fposmod(oy + yaw, 360.0), more)


# These in a line from one place to another, each turned by yaw (and a hair of its own).
func row(ids: Array, x0: float, z0: float, x1: float, z1: float, yaw := 0.0, y := 0.0, sloppy := 6.0) -> void:
	for i in ids.size():
		if ids[i] == "":
			continue
		var t := 0.5 if ids.size() == 1 else float(i) / (ids.size() - 1)
		p(ids[i], lerpf(x0, x1, t), lerpf(z0, z1, t), yaw + k.rng.randf_range(-sloppy, sloppy), y)


func rope(x0: float, z0: float, x1: float, z1: float, look := 1) -> void:
	var a := w(x0, z0)
	var c := w(x1, z1)
	var d := c - a
	var m := (a + c) * 0.5
	k.b("queue_rope", m.x, m.y, rad_to_deg(-d.angle()), {"look": look, "loose": true, "size": [snappedf((d.length() + 0.36) / 2.0, 0.001), 1.0, 1.0]})
	k.take(m.x, m.y, d.length() + 0.3, 0.3, rad_to_deg(-d.angle()), "a rope")


func tree(kind: String, x: float, z: float, yaw := 0.0, look := 0, big := 1.0, trunk := 1.1) -> void:
	k.b(kind, x, z, yaw, {"scale": big, "look": look, "loose": true})
	k.take(x, z, trunk, trunk, yaw, kind)


# A pole for the strings of lights, painted, with a gilded cap.
func pole(x: float, z: float, tall: float, color := "#5b2a78") -> void:
	var y := high(x, z)
	k.other({"type": "cylinder", "pos": k._at(x, y + tall * 0.5, z), "rot": [0, 0, 0], "size": [0.11, tall, 0.11], "color": color})
	k.other({"type": "cylinder", "pos": k._at(x, y + tall + 0.05, z), "rot": [0, 0, 0], "size": [0.17, 0.1, 0.17], "color": "#e0a030"})
	k.other({"type": "cylinder", "pos": k._at(x, y + 0.06, z), "rot": [0, 0, 0], "size": [0.24, 0.12, 0.24], "color": "#3a1b50"})
	k.take(x, z, 0.5, 0.5, 0.0, "a pole")


# A string of lights from one place to another, hanging through by `sag`: lengths of light_string (6 m, its ends at the top) end to end.
func strand(a: Vector3, c: Vector3, look := 1, sag := 0.7) -> void:
	var n := maxi(1, ceili(a.distance_to(c) / 9.2))
	sag = maxf(sag, 1.25) if n > 1 else 0.12   # (each length hangs through 0.5 m of its own: where two meet, the whole has to hang deeper or it kinks)
	var at := func(t: float) -> Vector3: return a.lerp(c, t) - Vector3(0, 4.0 * sag * t * (1.0 - t), 0)
	for i in n:
		var u: Vector3 = at.call(float(i) / n)
		var v: Vector3 = at.call(float(i + 1) / n)
		var d := v - u
		var flat := Vector2(d.x, d.z).length()
		var yaw := rad_to_deg(atan2(-d.z, d.x))
		var tilt := atan2(d.y, flat)
		var m := (u + v) * 0.5 + Vector3(sin(tilt) * cos(deg_to_rad(yaw)), -cos(tilt), -sin(tilt) * sin(deg_to_rad(yaw))) * 0.6   # (its foot, 0.6 m under the line between its ends)
		k.pieces.append({"type": "building", "kind": "light_string", "look": look, "pos": k._at(m.x, m.y, m.z), "rot": [0, snappedf(yaw, 0.1), snappedf(rad_to_deg(tilt), 0.1)], "size": [snappedf(d.length() / 6.0, 0.001), 1.0, 1.0]})


# A light that is part of a link.
func wired(x: float, y: float, z: float, color: String, reach: float, energy: float, link: int, start := "on") -> void:
	k.other({"type": "light", "pos": k._at(x, y, z), "color": color, "range": reach, "energy": energy, "always": true, "power": link, "power_start": start})


# A stall and what stands on it, each [id, across, turn]: `front` on the counter, `low` and `top` on a prize booth's shelves, `low` on a
# food stall's bench (its hotplate, across -1.42 to -0.62, is `hot`).
func stall(look: int, x: float, z: float, yaw: float, front: Array, low := [], top := []) -> void:
	home(x, z, yaw)
	b("nr_stall", 0, 0, 0, {"look": look, "pad": 0.02})
	var in_ := w(0, 0.35)
	k.light(in_.x, 2.45, in_.y, WARM if look < 4 else "#ff9ad0", 5.2, 1.5)
	for e: Array in front:
		p(e[0], e[1], 1.02, e[2] if e.size() > 2 else 0.0, COUNTER)
	for e: Array in low:
		p(e[0], e[1], _back(e, -0.96 if look >= 4 else -0.90), e[2] if e.size() > 2 else 0.0, LOW_SHELF if look >= 4 else (BENCH + 0.016 if e[1] < -0.6 else BENCH))
		if look >= 4 and k.size_of(e[0]).y > 0.58:
			k.said.append("%s is too tall for a booth's lower shelf" % e[0])
	for e: Array in top:
		p(e[0], e[1], _back(e, -0.96), e[2] if e.size() > 2 else 0.0, TOP_SHELF)


# How far back a thing stands on a shelf: in its middle, or as far forward as the wall behind makes it.
func _back(e: Array, middle: float) -> float:
	var s: Vector3 = k.size_of(e[0])
	var t := deg_to_rad(e[2] if e.size() > 2 else 0.0)
	return maxf(middle, -1.145 + (absf(cos(t)) * s.z + absf(sin(t)) * s.x) * 0.5)


# ---------------------------------------------------------------- the tents

const WALL := 0
const DOOR := 1
const FLAP := 2   # both teams, crouching
const SEAM := 3   # demons only

func canvas(form: int, set_: int, x: float, z: float, yaw: float) -> void:
	k.b("nr_canvas", x, z, yaw, {"look": form * 4 + set_, "loose": true})
	if form == WALL:
		k.take(x, z, 3.0, 0.3, yaw, "a canvas wall")


func _tents() -> void:
	for t: Array in TENTS:
		k.b("nr_tent", t[0], t[1], 0, {"look": t[2], "loose": true})
		k.take(t[0], t[1], 0.6, 0.6, 0.0, "a king pole")
	var a := Vector2(TENTS[0][0], TENTS[0][1])
	var r := Vector2(TENTS[1][0], TENTS[1][1])
	var f := Vector2(TENTS[2][0], TENTS[2][1])
	for i in 3:
		var s := -3.0 + 3.0 * i
		canvas([FLAP, WALL, WALL][i], 1, a.x + s, a.y - 4.34, 180)      # the menagerie: north, west
		canvas([WALL, SEAM, WALL][i], 1, a.x - 4.34, a.y + s, 270)
		canvas([WALL, DOOR, SEAM][i], 1, a.x + 4.5, a.y + s, 90)        # ...to the ring, to the fortune teller
		canvas([DOOR, WALL, WALL][i], 1, a.x + s, a.y + 4.5, 0)
		canvas([WALL, WALL, FLAP][i], 0, r.x + s, r.y - 4.34, 180)      # the ring: north, east, south
		canvas([SEAM, DOOR, WALL][i], 0, r.x + 4.34, r.y + s, 90)
		canvas([WALL, DOOR, WALL][i], 0, r.x + s, r.y + 4.34, 0)
		canvas([WALL, WALL, SEAM][i], 3, f.x - 4.34, f.y + s, 270)      # the fortune teller: west, south, east
		canvas([WALL, DOOR, WALL][i], 3, f.x + s, f.y + 4.34, 0)
		canvas([FLAP, WALL, WALL][i], 3, f.x + 4.34, f.y + s, 90)
	canvas(WALL, 1, a.x + 1.6, a.y - 2.9, 90)                          # screens inside: a way that turns
	canvas(WALL, 1, a.x + 0.2, a.y + 2.0, 0)
	canvas(SEAM, 3, f.x - 1.7, f.y - 2.9, 90)
	for t: Array in TENTS:
		k.light(t[0] + 0.5, 3.5, t[1] + 0.4, {1: EMBER, 0: WARM, 3: VIOLET}[t[2]], 7.5, 1.5)
	# the ring: logs round the pole, open towards the doors
	for i in 12:
		var an := TAU * (i + 0.5) / 12.0
		if i in [2, 3, 11, 0]:
			continue
		var q := r + Vector2(cos(an), sin(an)) * 2.75
		k.g("edge_logs", q.x, q.y, 1.42, 0.24, {"y": SAWDUST - 0.02, "thick": 0.26, "yaw": 90.0 - rad_to_deg(an)})
		k.take(q.x, q.y, 1.42, 0.3, 90.0 - rad_to_deg(an), "the ring")
	_menagerie(a)
	_ring(r)
	_fortune(f)
	# the forecourt between them
	home(-15.6, -14.2, 0.0)
	b("hell_brazier", -3.4, 3.2)
	b("hell_brazier", 3.4, -3.8)
	if not rough:
		b("sale_sign", 1.6, -3.9, 0, {"look": 14, "pad": 0.05})
	p("medieval/flag_red", -3.7, -3.0, 90)
	p("barrel", 3.6, -2.4)
	p("dungeon/barrel_large", -3.4, 0.2, 20)
	p("jack_o_lantern_grin", -3.3, 1.6, 90)
	p("jack_o_lantern_goofy", 0.6, 3.6, 10)
	p("dungeon/trunk_large_A", 3.3, 1.2, 280)
	p("dungeon/trunk_medium_A", 3.4, 2.4, 265)
	p("sport_bicycle", 3.9, -0.6, 95)
	p("med_banner", -3.6, -1.9, 90)


func _menagerie(c: Vector2) -> void:   # cages, all of them empty: the raccoon had the key
	home(c.x, c.y, 0.0)
	p("med_cage", -3.55, 1.35, 92)
	p("med_cage", -3.55, -0.95, 88)
	p("med_cage", -3.5, -1.98, 91)
	row(["med_cage", "med_cage"], 2.55, -3.5, 3.6, -3.5, 0, 0.0, 4.0)
	p("plush_raccoon", 3.6, -1.7, 200)
	p("dungeon/keyring", 2.7, -1.6, 40)
	p("hay", -1.0, -3.6, 5)
	p("hay", 0.4, -3.55, -8)
	p("med_bucket", -2.0, -3.4, 30)
	p("restaurant/crate_potatoes", 3.3, 3.3, 4)
	p("med_sack", 1.9, 3.6, 70)
	p("med_sack", 1.0, 3.6, 20)
	p("restaurant/crate_tomatoes", -0.5, 3.4, 0)
	p("med_bucket", -0.4, -1.2, 100)
	p("dungeon/barrel_small", 3.7, 1.7)
	p("med_bucket", 0.1, 0.95, 5)
	p("dungeon/barrel_small", -3.6, 2.4)


func _ring(c: Vector2) -> void:
	home(c.x, c.y, 0.0)
	# seats round it
	row(["bench", "bench"], -3.7, -1.9, -3.7, 1.8, 90, 0.0, 3.0)
	p("bench", 0.6, -3.75, 2)
	p("bench", 3.75, 2.3, 92)
	p("bench", -2.3, 3.75, 0)
	# the act: a tricycle, a drum to balance on, hoops, clubs, three stools nobody tamed anything with
	p("sport_tricycle", 1.35, 0.6, 210)
	p("dungeon/barrel_large", -1.35, -0.9, 0)
	p("dungeon/stool", -1.5, 0.6)
	p("dungeon/stool", -0.7, 1.35)
	p("dungeon/stool", -1.75, 1.5)
	p("sport_beachball", 0.5, -1.5)
	p("sport_beachball", 1.6, -0.8)
	p("pool_ring_candy", 0.45, 1.6, 0)
	row(["weapon_club", "weapon_club"], -0.2, -1.95, 0.5, -2.2, 60, 0.0, 20)
	# the knife thrower's corner, and somebody who said yes
	p("medieval/target", -2.95, -3.55, 25)
	p("med_dummy", -1.35, -3.7, 10)
	p("weapon_dagger", -2.3, -2.5, 30)
	p("weapon_dagger", 1.95, -3.35, 15)
	p("dungeon/trunk_large_A", 2.6, 3.7, 3)
	p("band_bassdrum", 3.6, -1.65, 270)


func _fortune(c: Vector2) -> void:
	home(c.x, c.y, 0.0)
	if not rough:
		k.m("furniture/rug_oval_A", c.x + 1.9, c.y + 0.1, 90, {"scale": 1.35, "loose": true})
	p("dungeon/table_small", 2.0, 0.2, 0)
	p("med_throne", 3.4, 0.2, 270)
	p("dungeon/chair", 0.75, 0.2, 90)
	p("med_candles", 3.6, 1.8, 20)
	p("med_candles", 3.6, -1.4, 0)
	p("halloween/skull", 2.3, -1.4, 200)
	p("bookcase_tall_hell", 1.3, -4.0, 0)
	p("bookcase_tall_hell", 2.45, -4.0, 0)
	p("potion_jar_squat", -1.05, -3.8, 0)
	p("potion_jar_tall", -0.45, -3.9, 0)
	p("potion_jar_squat", 0.15, -3.85, 0)
	p("rocking_chair", -3.3, 0.5, 100)
	p("halloween/lantern_standing_gothic", -3.6, -0.75, 0)
	p("books", -2.7, 2.3, 50)
	p("books", 0.6, 2.6, 160)
	p("halloween/skull", -3.6, 1.85, 60)
	p("med_cauldron", 3.2, 3.4, 0)
	p("potion_jar_tall", 2.2, 3.7, 0)
	p("dungeon/chair", -1.5, 3.6, 170)
	p("dungeon/trunk_medium_A", -2.4, 3.7, 0)


# ---------------------------------------------------------------- the big wheel, and what is behind it

const WHEEL := Vector2(1.0, -20.0)

func _wheel() -> void:
	home(WHEEL.x, WHEEL.y, 0.0)
	b("big_wheel", 0, 0, 0, {"look": 2, "pad": 0.1})
	for i in 5:   # its rim, from in front, and its hub from both sides
		var an := TAU * i / 5.0 + PI * 0.5
		k.light(WHEEL.x + cos(an) * 5.0, 11.7 + sin(an) * 5.0, WHEEL.y + 3.4, PINK if i % 2 == 0 else "#ff8a4a", 9.0, 4.0)
	k.light(WHEEL.x, 11.7, WHEEL.y + 3.0, "#ffc070", 7.0, 4.0)
	k.light(WHEEL.x, 11.7, WHEEL.y - 3.4, PINK, 14.0, 4.0)
	k.light(WHEEL.x + 5.6, 3.0, WHEEL.y + 2.0, EMBER, 8.0, 1.8)
	k.light(WHEEL.x - 5.0, 1.7, WHEEL.y + 4.2, WARM, 7.0, 1.4)
	k.light(WHEEL.x, 2.4, WHEEL.y - 5.6, EMBER, 8.0, 1.3)
	# the way to its stairs
	rope(-6.6, 5.0, -2.2, 5.0)
	rope(-1.4, 4.6, 6.6, 4.6)
	rope(7.4, 4.0, 7.4, -1.4)
	b("nr_kiosk", 7.0, 7.0, 190, {"look": 0, "scale": 1.0, "pad": 0.1})
	k.light(WHEEL.x + 7.0, 2.3, WHEEL.y + 6.2, WARM, 4.5, 1.2)
	p("dungeon/stool", 7.0, 7.3, 20)
	p("dungeon/trunk_large_A", -4.4, 6.0, 5)
	p("beach_cooler", 4.9, 5.6, 10)
	p("dungeon/barrel_small", 5.9, 5.5)
	# what fell out of the pockets of whoever went round
	p("sport_volleyball", -2.4, -0.6, 0)
	p("dungeon/keyring", 2.6, -1.4, 60)
	p("yard_umbrella_red", -3.7, 1.2, 0)
	p("sport_beachball", 5.8, -1.0, 0)
	p("plush_raccoon", -5.6, -1.6, 30)
	p("med_bucket", 6.0, 1.0, 0)
	# behind it: the fireworks, and the lever
	home(WHEEL.x, -27.4, 0.0)
	b("power_lever_floor_medieval", 0, -0.3, 0, {"look": 1, "power": 1, "pad": 0.2})
	k.fx("fireworks_halos", WHEEL.x - 9.0, 0.2, -30.0, {"power": 1, "power_start": "off"})
	k.fx("fireworks_willows", WHEEL.x + 8.0, 0.2, -30.0, {"power": 1, "power_start": "off"})
	k.fx("fireworks_rings", WHEEL.x, 0.2, -30.2, {"power": 1, "power_start": "off"})
	row(["rocket_big", "rocket_horns", "rocket_halo", "rocket_big"], 1.6, -2.3, 4.2, -2.4, 0)
	row(["rocket_classic", "rocket_halo", "rocket_horns"], 1.7, -1.3, 3.1, -1.4, 0)
	row(["rocket_horns", "rocket_halo", "rocket_classic", "rocket_heart"], -1.6, -2.4, -3.7, -2.3, 0)
	p("tnt_crate", -5.0, -2.2, 10)
	p("tnt_crate", -5.95, -2.1, -20)
	p("powder_keg", -5.3, -1.2, 0)
	p("powder_keg", 5.3, -2.2, 0)
	p("crate", 6.7, -2.3, 12)
	p("crate", 6.8, -1.0, 40)
	p("fire_extinguisher", -1.2, -1.0, 0)
	p("rocket_big", 0.9, -2.4, 0)
	b("hell_path_light", -3.2, -0.6)
	b("hell_path_light", 4.2, -0.4)


# ---------------------------------------------------------------- the staff's wagons

func _staff() -> void:
	home(0, 0, 0)
	b("nr_wagon", 14.6, -25.2, 15, {"look": 0, "pad": 0.1})
	b("nr_wagon", 20.4, -20.8, 330, {"look": 1, "pad": 0.1})
	b("nr_wagon", 28.0, -15.2, 270, {"look": 2, "pad": 0.1})
	b("outhouse", 12.6, -29.4, 0, {"look": 3, "pad": 0.05})
	b("firepit_stone", 25.0, -20.0, 0, {"look": 2})
	k.fx("fire", 25.0, high(25, -20) + 0.25, -20.0)
	k.light(25.0, 1.4, -20.0, EMBER, 7.0, 1.8)
	k.light(16.2, 2.6, -21.6, WARM, 5.5, 1.2)
	k.light(21.6, 2.4, -17.4, WARM, 5.0, 1.1)
	k.light(24.6, 2.4, -14.8, WARM, 5.0, 1.0)
	k.light(26.0, 2.6, -28.6, VIOLET, 7.0, 1.2)
	b("clothes_rack", 19.4, -28.8, 0, {"look": 1})
	b("picnic_table", 17.2, -15.6, 60, {"look": 3})
	tree("evil_tree_small", 29.2, -29.0, 40, 0)
	tree("charred_snag", 21.6, -29.0, 200, 0, 0.8)
	tree("evil_tree_small", 13.0, -20.2, 100, 1)
	k.starts(Vector2(0, 25.4), Vector2(25.5, -26.4))
	if rough:
		return
	# round the fire
	p("dungeon/chair", 23.5, -19.6, 80)
	p("rocking_chair", 24.4, -21.7, 15)
	p("yard_chair_red", 26.7, -20.6, 290)
	p("dungeon/barrel_small", 26.6, -19.2)
	p("med_cauldron", 26.8, -21.9, 0)
	p("band_accordion", 23.1, -21.0, 40)
	# the wagons' own things
	p("trash_can", 12.8, -22.9)
	p("dungeon/trunk_large_A", 16.9, -26.0, 108)
	p("dungeon/trunk_medium_A", 17.0, -24.8, 100)
	p("city/box_A", 18.4, -23.3, 20)
	p("city/box_B", 17.6, -22.5, 50)
	p("tool_box", 22.9, -23.4, 65)
	p("med_wheel", 18.0, -18.9, 60)
	p("tool_paint_red", 22.0, -15.9)
	p("tool_paint_red", 22.6, -16.4)
	p("dungeon/barrel_large", 29.4, -18.6)
	p("med_handcart", 29.2, -11.9, 0)
	p("hay", 29.4, -24.2, 85)
	p("hay", 29.3, -22.8, 95)
	p("jack_o_lantern_scary", 26.3, -17.2, 200)
	p("furniture/armchair", 18.0, -28.6, 0)
	p("halloween/lantern_standing_gothic", 16.6, -29.6, 0)
	p("med_bucket", 14.4, -29.6, 0)
	p("trash_can", 11.0, -29.7, 0)
	p("trash_bag_pile", 24.0, -29.5, 5)
	home(17.2, -15.6, 60)
	p("med_tankard", -0.55, 0.05, 20, PICNIC)
	p("med_tankard", 0.5, -0.05, 200, PICNIC)
	home(0, 0, 0)
	p("dungeon/trunk_small_A", 14.9, -17.0, 40)


# ---------------------------------------------------------------- the food row

const PICNICS := [[-21.0, -5.4, 12], [-16.6, -4.4, 80], [-20.4, 0.9, 95], [-15.2, 2.2, 15], [-20.0, 6.8, 160], [-13.2, -1.9, 100], [-14.4, 7.4, 70]]

func _food() -> void:
	stall(0, -27.4, -6.3, 90, [["restaurant/ketchup", -1.35], ["restaurant/mustard", -1.05], ["restaurant/food_burger", 0.1, 10], ["restaurant/food_burger", 1.0, 40]],
			[["restaurant/pan_A", -1.02, 90], ["restaurant/food_burger", 0.2, 5], ["restaurant/jar_A_large", 1.05], ["restaurant/jar_B_medium", 1.48]])
	stall(1, -27.4, -2.1, 90, [["restaurant/jar_A_large", -1.4], ["restaurant/jar_B_medium", -0.9], ["restaurant/bowl", 0.2], ["restaurant/jar_A_large", 1.25]],
			[["restaurant/pot_A", -1.0, 0], ["restaurant/bowl", 0.1], ["restaurant/jar_A_large", 0.85], ["restaurant/jar_B_medium", 1.35]])
	stall(2, -27.4, 3.5, 90, [["restaurant/mustard", -1.35], ["bread_basket", -0.5, 0], ["restaurant/jar_A_large", 0.55], ["restaurant/food_ingredient_tomato", 1.25]],
			[["restaurant/pot_A", -1.0, 0], ["pumpkin", 0.3], ["restaurant/jar_B_medium", 1.1]])
	stall(3, -27.4, 7.7, 90, [["donut_tower", -1.2], ["cupcake_giant", -0.35], ["restaurant/ketchup", 0.4], ["bread_basket", 1.1]],
			[["restaurant/pan_A", -1.02, 90], ["cupcake_giant", 0.3], ["bread_basket", 1.15, 0]])
	home(0, 0, 0)
	# the gap in the middle of the row: the way in behind it, a grill, what they threw out
	b("hell_street_lamp", -25.4, 0.7, 90, {"pad": 0.05})
	p("town_grill", -22.2, -8.0, 4)
	p("barrel", -30.3, 1.0)
	p("crate", -30.2, -3.2, 5)
	p("crate", -30.2, -4.3, 85)
	p("trash_bag_pile", -30.0, 5.2, 90)
	p("restaurant/crate_potatoes", -29.9, 11.0, 0)
	p("barrel", -30.2, 7.9)
	p("restaurant/crate_potatoes", -15.2, -7.7, 8)
	for i in PICNICS.size():
		var t: Array = PICNICS[i]
		home(0, 0, 0)
		b("picnic_table", t[0], t[1], t[2], {"look": [3, 5, 3, 3, 5, 3, 5][i], "pad": 0.1})
		home(t[0], t[1], t[2])
		var on: Array = [[["restaurant/food_dinner", -0.45, 20], ["dungeon/bottle_A_brown", 0.35, 0]], [["med_tankard", 0.2, 60], ["med_tankard", -0.55, 200]],
				[["restaurant/food_burger", 0.4, 0], ["restaurant/ketchup", -0.2, 0]], [["dungeon/bottle_C_brown", 0.0, 0]], [["restaurant/food_dinner", -0.4, 0], ["restaurant/mustard", 0.4, 0]],
				[["dungeon/candle_melted", 0.0, 90]], [["restaurant/food_dinner", 0.4, 0], ["med_tankard", -0.4, 10]]][i]
		for e: Array in on:
			p(e[0], e[1], 0.0, e[2], PICNIC)
	home(0, 0, 0)
	p("trash_can", -22.7, -2.4, 90)
	p("trash_can", -18.0, 4.6)
	p("trash_can", -24.9, 9.6)
	p("barrel", -18.4, -7.0)
	p("barrel", -17.4, -7.2)
	p("dungeon/stool", -17.9, -6.0)
	p("dungeon/barrel_large", -12.5, 4.7, 60)
	p("dungeon/stool", -11.3, 5.2)
	p("dungeon/stool", -12.9, 6.0)
	p("pumpkin", -12.2, -5.6)
	p("pumpkin", -13.4, -5.4)
	p("jack_o_lantern_scary", -12.9, -6.7, 100)
	p("beach_cooler", -18.8, 3.0, 40)
	p("sport_tricycle", -23.0, 3.8, 30)
	p("med_wheel", -11.6, 2.7, 80)
	p("restaurant/menu", -24.7, -3.9, 80)
	p("restaurant/menu", -24.8, 5.4, 95)
	p("restaurant/chair_A", -12.0, -4.0, 200)
	p("restaurant/chair_A", -17.4, 6.8, 20)


# ---------------------------------------------------------------- the carousel

func _carousel() -> void:
	home(0, 0, 0)
	k.b("carousel", 0, 0, 0, {"look": 2, "pad": 0.6})
	k.light(0, 3.2, 5.4, WARM, 8.0, 1.6)
	k.light(-4.8, 3.2, -2.8, WARM, 8.0, 1.6)
	k.light(4.8, 3.2, -2.8, WARM, 8.0, 1.6)
	row(["city/bench"], -6.6, 3.6, -6.6, 3.6, 120)
	row(["city/bench"], 6.7, 3.6, 6.7, 3.6, 240)
	row(["city/bench"], 5.2, -5.6, 5.2, -5.6, 317)
	p("sport_beachball", -5.9, 4.9)
	p("plush_raccoon", 7.4, 2.4, 250)
	p("trash_can", -5.9, -4.6)
	p("pumpkin", 4.2, 6.7)
	p("jack_o_lantern_grin", -4.4, 6.5, 200)
	p("tiki_torch", -7.0, -1.8)
	p("tiki_torch", 7.0, -1.8)


# ---------------------------------------------------------------- the prize booths

func _prizes() -> void:
	stall(4, 27.4, -5.6, 270, [["sport_volleyball", -1.2], ["sport_volleyball", -0.7], ["winter_present_flat", 0.7, 5]],
			[["plush_raccoon", -1.3], ["plush_raccoon", -0.6], ["sarge_penguin", 0.2], ["plush_raccoon", 1.0]], [["pool_ducky_devil", -1.2], ["pool_ducky_angel", -0.4], ["pool_ducky_yellow", 0.4], ["pool_ducky_devil", 1.2]])
	stall(5, 27.4, -1.4, 270, [["potion_jar_squat", -1.2], ["potion_jar_squat", 0.0], ["potion_jar_tall", 1.2]],
			[["dungeon/trunk_small_A", -1.2], ["sport_volleyball", -0.3], ["plush_raccoon", 0.5], ["dungeon/trunk_small_A", 1.3]], [["sarge_penguin", -1.1], ["sport_beachball", -0.3], ["pool_ducky_angel", 0.55], ["sarge_penguin", 1.35]])
	stall(6, 27.4, 4.4, 270, [["pumpkin", -1.0], ["band_tambourine", 0.0], ["med_bucket", 1.0, 0]],
			[["winter_present_round", -1.2], ["winter_present_flat", -0.2], ["winter_present_round", 0.85]], [["winter_present_box", -1.2], ["sarge_penguin", -0.5], ["winter_present_box", 0.2], ["pool_ducky_devil", 1.1]])
	# the island in the middle: two pairs, back to back
	stall(5, 17.0, -2.2, 270, [["sport_volleyball", -1.2], ["sport_volleyball", -0.6], ["dungeon/bottle_A_brown", 0.6]],
			[["pool_ducky_yellow", -1.3], ["sport_volleyball", -0.5], ["pool_ducky_angel", 0.35], ["sport_volleyball", 1.2]], [["sport_beachball", -1.1], ["plush_raccoon", -0.2], ["sport_beachball", 0.75]])
	stall(4, 17.0, 2.0, 270, [["dungeon/bottle_C_brown", -1.1], ["dungeon/bottle_C_brown", -0.3], ["dungeon/bottle_C_brown", 0.5]],
			[["dungeon/trunk_medium_A", -1.0], ["band_accordion", 0.0], ["dungeon/trunk_small_A", 1.1]], [["rocket_heart", -1.2], ["rocket_star", -0.6], ["rocket_heart", 0.0], ["sarge_penguin", 1.0]])
	stall(6, 20.5, -2.2, 90, [["med_tankard", -1.1], ["med_tankard", -0.4], ["winter_present_flat", 0.9, 0]],
			[["sarge_penguin", -1.3], ["sarge_penguin", -0.6], ["sarge_penguin", 0.1], ["plush_raccoon", 1.1]], [["winter_present_box", -1.0], ["pool_ducky_angel", 0.0], ["winter_present_box", 1.1]])
	stall(4, 20.5, 2.0, 90, [["pumpkin", -1.0], ["pumpkin", 0.0], ["band_tambourine", 1.0]],
			[["pool_ducky_angel", -1.2], ["dungeon/trunk_small_A", -0.3], ["plush_raccoon", 0.6], ["pool_ducky_devil", 1.3]], [["sport_beachball", -1.0], ["sarge_penguin", 0.0], ["sport_beachball", 1.0]])
	# the bell and hammer: its button on a post beside it
	home(13.4, -11.4, 0.0)
	b("nr_striker", 0, 0, 0, {"look": 1, "power": 3})
	var q := w(1.5, 1.1)
	k.other({"type": "block", "pos": k._at(q.x, high(q.x, q.y) + 0.5, q.y), "rot": [0, 0, 0], "size": [0.34, 1.0, 0.24], "color": "#5b2a78"})
	k.other({"type": "block", "pos": k._at(q.x, high(q.x, q.y) + 1.03, q.y), "rot": [0, 0, 0], "size": [0.44, 0.06, 0.34], "color": "#e0a030"})
	k.take(q.x, q.y, 0.5, 0.5, 0.0, "a button's post")
	b("power_button_medieval", 1.5, 1.22, 0, {"look": 1, "power": 3, "y": 0.62, "loose": true})
	k.light(13.6, 3.4, -9.8, PINK, 6.5, 1.8)
	p("tool_hammer_sledge", -1.4, 1.3, 70)
	p("tool_hammer_sledge", -1.5, -0.5, 100)
	p("tool_hammer_sledge", 0.3, 1.8, 8)
	home(0, 0, 0)
	b("hell_street_lamp", 24.6, 1.4, 270, {"pad": 0.05})
	k.light(23.8, 3.2, -5.0, "#ff9ad0", 6.0, 1.0)
	k.light(13.0, 3.2, 5.4, "#ff9ad0", 6.0, 1.0)
	p("crate", 29.9, 1.4, 10)
	p("crate", 30.1, 0.4, 0)
	p("city/box_A", 29.9, 7.2, 30)
	p("city/box_B", 30.1, -8.0, 60)
	p("city/box_A", 30.1, -3.4, 10)
	p("barrel", 14.6, 4.9)
	p("dungeon/barrel_small", 14.9, -4.9)
	p("dungeon/stool", 14.9, 0.0)
	p("dungeon/stool", 25.2, -3.4)
	p("dungeon/stool", 22.6, 0.0)
	p("bench", 18.8, 5.6, 3)
	p("bench", 18.6, -5.7, 0)
	p("trash_can", 21.6, 5.4, 90)
	p("winter_present_box", 24.8, 6.9, 30)
	p("trash_can", 11.9, 1.2)
	p("pumpkin", 11.9, -2.6)
	p("pumpkin", 12.6, -3.5)
	p("sport_bicycle", 22.5, -8.2, 15)
	p("hay", 26.9, 8.4, 5)
	p("hay", 28.4, 8.6, -4)
	p("jack_o_lantern_goofy", 25.4, 8.9, 180)


# ---------------------------------------------------------------- the stage

func _stage() -> void:
	home(-27.0, 20.0, 90.0)
	b("nr_stage", 0, 0, 0, {"look": 1, "pad": 0.05})
	for e: Array in [[-2.6, PINK], [-0.4, WARM], [1.8, VIOLET]]:
		var q := w(e[0], 0.9)
		wired(q.x, 4.0, q.y, e[1], 6.5, 2.4, 2)
	var f := w(-0.4, 3.6)
	wired(f.x, 3.4, f.y, WARM, 7.0, 1.2, 2)
	var u := w(-0.4, 0.0)
	k.light(u.x, 0.9, u.y, EMBER, 4.0, 0.7)
	b("power_lever_floor_medieval", -4.5, 1.3, 0, {"look": 1, "power": 2, "pad": 0.1})
	# the band went for a smoke
	p("band_bassdrum", -0.5, -0.9, 0, DECK)
	p("band_snare", 0.35, -0.35, 330, DECK)
	p("band_organ", -2.7, -1.2, 25, DECK)
	p("band_bass", 1.45, -1.1, 340, DECK)
	p("band_guitar", -1.55, 0.25, 15, DECK)
	p("band_guitar", 1.1, 0.7, 345, DECK)
	p("band_tuba", -2.85, 0.6, 30, DECK)
	p("dungeon/stool", -0.55, 0.2, 0, DECK)
	p("band_trumpet", -0.4, 1.35, 5, DECK)
	p("band_tambourine", 2.0, 0.2, 5, DECK)
	# the house: hay and benches, some of them knocked about by the applause
	row(["hay", "hay", "hay"], -2.4, 5.4, 1.8, 5.4, 0, 0.0, 4)
	row(["bench", "bench"], -2.5, 7.0, 0.2, 7.0, 0, 0.0, 5)
	p("bench", 2.4, 7.3, 25)
	row(["hay", "hay"], -1.7, 8.7, 0.3, 8.7, 0, 0.0, 6)
	p("bench", 2.4, 9.0, -14)
	p("bench", -3.6, 8.9, 8)
	p("med_tankard", -0.9, 7.9, 0)
	p("restaurant/food_ingredient_tomato", 0.9, 4.0, 0)
	p("restaurant/food_ingredient_tomato", -0.7, 3.6, 0)
	p("restaurant/crate_tomatoes", 3.9, 5.4, 5)
	p("restaurant/food_ingredient_tomato", 2.8, 5.7, 0)
	# backstage and under it
	p("dungeon/trunk_large_A", -2.6, -3.1, 3)
	p("dungeon/trunk_medium_A", -1.5, -3.2, 10)
	p("band_organ", -4.6, -1.0, 70)
	p("med_banner", -4.9, -2.9, 40)
	p("dungeon/barrel_small", -0.2, -0.9, 20)
	p("dungeon/candle_melted", 0.9, 0.6, 0)
	p("band_guitar", -1.0, 0.5, 40)
	home(0, 0, 0)
	b("hell_brazier", -24.0, 13.0)
	b("hell_brazier", -23.6, 26.6)
	tree("charred_hollow", -28.6, 12.6, 60, 0, 0.9, 1.6)
	tree("evil_tree_small", -29.0, 28.4, 10, 3)
	tree("evil_tree_med", -15.0, 27.4, 120, 0, 0.8, 1.2)
	k.light(-24.0, 2.6, 27.0, EMBER, 6.0, 1.0)
	p("jack_o_lantern_grin", -26.3, 13.2, 80)
	p("jack_o_lantern_scary", -24.9, 27.4, 100)
	p("pumpkin", -26.2, 27.8)
	p("dungeon/barrel_small", -12.0, 21.6)
	p("barrel", -11.8, 13.4)
	p("crate", -12.9, 13.0, 20)
	p("med_handcart", -16.0, 13.2, 190)
	p("trash_can", -12.4, 24.4)
	p("yard_chair_red", -15.2, 24.2, 200)
	p("yard_chair_red", -16.4, 24.6, 170)
	p("hay", -20.4, 27.6, 30)


# ---------------------------------------------------------------- The Line

const LINE_X := 5.6
const LINE_Z := 13.7
const LANE := 1.3

func _line() -> void:
	home(0, 0, 0)
	k.b("nr_kiosk", 0, 11.4, 0, {"look": 1, "pad": 0.05})
	k.light(0, 2.7, 13.6, WARM, 5.5, 1.5)
	for i in 7:   # a switchback: open on the right, on the left, on the right...
		var z := LINE_Z + LANE * i
		if i % 2 == 0:
			rope(-LINE_X, z, LINE_X - 1.5, z)
		else:
			rope(-LINE_X + 1.5, z, LINE_X, z)
	rope(-LINE_X - 0.5, LINE_Z, -LINE_X - 0.5, LINE_Z + LANE * 6.0)
	rope(LINE_X + 0.5, LINE_Z, LINE_X + 0.5, LINE_Z + LANE * 6.0)
	# Whoever stood here left their things; the nearer the window, the longer ago.
	var mid := func(i: int) -> float: return LINE_Z + LANE * (i + 0.5)
	p("city/box_B", 2.6, mid.call(5), 10)
	p("yard_chair_red", 0.6, mid.call(5), 175)
	p("beach_cooler", -0.4, mid.call(5), 0)
	p("yard_umbrella_red", -3.0, mid.call(5), 0)
	p("dungeon/trunk_small_A", 4.4, mid.call(5), 80)
	p("furniture/armchair", -3.4, mid.call(4), 178)
	p("books", -1.6, mid.call(4), 30)
	p("tv_flat_stand", 1.6, mid.call(4), 180)
	p("restaurant/chair_A", 3.6, mid.call(4), 185)
	p("rocking_chair", 3.2, mid.call(3), 170)
	p("dungeon/trunk_medium_A", 1.4, mid.call(3), 0)
	p("dungeon/trunk_small_A", 0.5, mid.call(3), 20)
	p("med_sack", -3.7, mid.call(2), 0)
	p("med_throne", -1.2, mid.call(2), 180)
	p("med_tankard", -0.1, mid.call(2), 30)
	p("med_bucket", 2.3, mid.call(2), 0)
	p("halloween/skull", 4.0, mid.call(1), 200)
	p("halloween/bone_C", 3.0, mid.call(1), 20)
	p("acre_urn", 0.7, mid.call(1), 0)
	p("halloween/gravestone", -2.6, mid.call(1), 180)
	p("halloween/ribcage", 0.6, mid.call(0), 170)      # first in line
	p("halloween/skull", -0.35, mid.call(0), 185)
	p("halloween/bone_C", 1.6, mid.call(0), 60)
	p("dungeon/candle_melted", -1.3, mid.call(0), 0)
	p("halloween/gravestone", -3.2, mid.call(0), 180)


# ---------------------------------------------------------------- the junk corner

func _junk() -> void:
	home(0, 0, 0)
	b("merry_go_round", 15.2, 15.0, 0, {"look": 3})
	b("trampoline", 26.8, 14.0, 0, {"look": 1})
	k.other({"type": "bouncy", "pos": [26.8, high(26.8, 14.0) + 0.70 - 0.37, 14.0], "rot": [0, 0, 0], "look": 0})
	b("mu_crates", 26.0, 21.6, 90, {"pad": 0.1})
	b("dumpster_open", 28.9, 27.6, 270, {"look": 2, "pad": 0.1})
	b("nr_wagon", 14.0, 26.6, 80, {"look": 0, "pad": 0.1})
	tree("charred_leaning", 19.6, 13.4, 210, 3, 0.9, 1.2)
	tree("evil_tree_small", 29.2, 18.2, 0, 0)
	k.light(15.2, 3.0, 17.8, EMBER, 7.0, 1.2)
	k.light(22.4, 3.0, 22.4, VIOLET, 7.0, 1.4)
	k.light(26.4, 2.8, 17.6, EMBER, 6.0, 1.0)
	k.light(17.6, 2.8, 24.0, WARM, 5.5, 1.0)
	b("hell_brazier", 21.6, 11.2)
	# the outhouses nobody would sign for, in a rank
	var kinds := ["outhouse_prop_hell", "outhouse_prop", "outhouse_prop_red", "outhouse_prop_hell", "outhouse_prop_red"]
	for i in kinds.size():
		p(kinds[i], 18.0 + 1.75 * i, 29.2, 180 + k.rng.randf_range(-7, 7))
	p("outhouse_prop", 23.6, 26.9, 250)
	p("outhouse_prop_hell", 21.9, 26.6, 95)
	# rides that failed the inspection
	p("pool_float_pink", 11.9, 19.9, 200)
	p("pool_float_pink", 13.8, 20.4, 160)
	p("pool_float_pink", 15.9, 20.0, 215)
	p("med_wheel", 18.4, 16.3, 40)
	p("med_wheel", 17.6, 12.0, 100)
	p("sport_tricycle", 13.0, 12.6, 30)
	p("furniture/armchair", 20.4, 22.0, 200)
	p("tv_flat_stand", 19.4, 24.3, 10)
	p("restaurant/fridge_A", 29.7, 24.3, 270)
	p("tool_sawhorse", 21.6, 15.6, 30)
	p("tool_sawhorse", 23.0, 16.2, 40)
	p("tool_box", 22.0, 17.4, 70)
	p("trash_bag_pile", 26.0, 26.4, 20)
	p("trash_bag_pile", 26.6, 28.2, 200)
	p("trash_can", 27.2, 25.0)
	p("trash_can", 26.8, 29.8, 5)
	p("crate", 22.9, 19.8, 25)
	p("crate", 23.0, 23.6, 0)
	p("crate", 28.6, 20.8, 15)
	p("dungeon/barrel_small", 28.9, 22.3, 40)
	p("hay", 12.0, 15.4, 80)
	p("hay", 12.2, 17.0, 95)
	p("barrel", 23.7, 12.4)
	p("barrel", 24.4, 11.2)
	p("dungeon/barrel_large", 29.4, 11.4)
	p("jack_o_lantern_goofy", 17.0, 23.2, 170)
	p("sport_tricycle", 24.0, 25.2, 120)
	if not rough:
		b("sale_sign", 12.4, 22.6, 285, {"look": 4, "pad": 0.05})


# ---------------------------------------------------------------- the gate

func _gate() -> void:
	home(0, 0, 0)
	k.b("nr_gate", 0, 30.72, 180, {"pad": 0.05, "loose": true})
	k.take(0, 30.05, 9.2, 1.5, 0.0, "the gate")
	for s: float in [-1.0, 1.0]:
		home(s * 7.2, 27.4, 180.0 + s * 58.0)   # (their windows to the path, their doors away from it)
		b("nr_kiosk", 0, 0, 0, {"look": 0, "pad": 0.05})
		var q := w(0.0, 1.9)
		k.light(q.x, 2.3, q.y, WARM, 5.0, 1.4)
		p("dungeon/stool", 0.25, -0.1, 0)
		p("dungeon/trunk_small_A", -0.6, 0.5, 30)
	k.light(-3.0, 3.6, 28.0, WARM, 7.0, 1.6)
	k.light(3.0, 3.6, 28.0, WARM, 7.0, 1.6)
	home(0, 0, 0)
	b("tube_man", -12.6, 29.2, 180, {"look": 0, "loose": true})
	k.take(-12.6, 29.2, 1.4, 1.4, 0.0, "a tube man")
	b("tube_man", 10.9, 29.6, 180, {"look": 1, "loose": true})
	k.take(10.9, 29.6, 1.0, 1.4, 0.0, "a tube man")
	if not rough:
		b("sale_sign", -4.4, 26.0, 20, {"look": 10, "pad": 0.05})
	p("trash_can", 4.6, 26.6)
	p("barrel", -5.0, 28.9)
	p("jack_o_lantern_grin", 2.4, 28.8, 180)
	p("jack_o_lantern_scary", -2.4, 28.8, 180)
	p("pumpkin", 5.0, 28.6)
	p("city/bench", -7.8, 24.6, 160)
	p("city/bench", 7.9, 24.6, 200)
	p("dungeon/trunk_large_A", 6.0, 23.9, 30)
	p("sarge_penguin", -6.4, 24.2, 180)


# ---------------------------------------------------------------- strings of lights, lamps, embers

func _lamps() -> void:
	home(0, 0, 0)
	for e: Array in [[-7.0, 23.2, 135], [7.0, 23.2, 225], [-11.4, 10.2, 45], [11.8, 10.4, 315], [11.6, -13.8, 270], [-7.4, -11.9, 0], [10.9, -25.2, 270], [-21.4, 10.8, 180]]:
		k.b("hell_street_lamp", e[0], e[1], e[2], {"pad": 0.05})
	var tall := 4.4
	var ring := []
	for i in 8:
		var an := TAU * (i + 0.5) / 8.0
		var q := Vector2(cos(an), sin(an)) * (PLAZA_R + 0.1)
		pole(q.x, q.y, tall)
		ring.append(Vector3(q.x, tall + PLAZA, q.y))
	for i in 8:
		strand(Vector3(0, 7.15, 0), ring[i], 1, 0.5)
		strand(ring[i], ring[(i + 1) % 8], 3, 0.4)
	# to the gate, down both sides of The Line
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * 7.0, tall, 13.2)
		var c := Vector3(s * 7.2, tall, 20.6)
		pole(a.x, a.z, tall)
		pole(c.x, c.z, tall)
		strand(ring[1 if s > 0.0 else 2], a, 1)
		strand(a, c, 1)
		strand(c, Vector3(s * 3.75, 5.9, 30.0), 1)
		strand(a, Vector3(0, 4.45, 11.4), 3, 0.4)
	strand(Vector3(-7.2, tall, 20.6), Vector3(7.2, tall, 20.6), 1, 0.9)
	strand(Vector3(-7.0, tall, 13.2), Vector3(7.2, tall, 20.6), 0, 0.8)
	# over the food court
	var mid := Vector3(-18.4, 4.8, -2.4)
	pole(mid.x, mid.z, mid.y)
	var low := Vector3(-16.9, 4.8, 9.6)
	pole(low.x, low.z, low.y)
	for z: float in [-6.3, -2.1, 3.5]:
		strand(mid, Vector3(-27.4, 4.2, z), 1, 0.6)
	strand(low, Vector3(-27.4, 4.2, 7.7), 1, 0.6)
	strand(mid, low, 1, 0.8)
	strand(mid, ring[4], 1, 0.6)
	strand(mid, ring[3], 1, 0.6)
	strand(low, ring[3], 3, 0.6)
	# the forecourt of the tents
	strand(Vector3(-15.5, 5.7, -23.5), Vector3(-24.5, 5.7, -14.5), 3, 1.0)
	strand(Vector3(-15.5, 5.7, -23.5), ring[5], 1, 0.9)
	strand(Vector3(-24.5, 5.7, -14.5), mid, 1, 0.9)
	# between the booths
	for z: float in [-2.2, 2.0]:
		strand(Vector3(17.0, 4.2, z), ring[7 if z < 0.0 else 0], 1, 0.6)
	strand(Vector3(20.5, 4.2, -2.2), Vector3(27.4, 4.2, -5.6), 1, 0.4)
	strand(Vector3(20.5, 4.2, -2.2), Vector3(27.4, 4.2, -1.4), 1, 0.4)
	strand(Vector3(20.5, 4.2, 2.0), Vector3(27.4, 4.2, 4.4), 1, 0.4)
	strand(Vector3(17.0, 4.2, -2.2), Vector3(13.4, 5.4, -11.4), 3, 0.6)
	# the stage, the staff, the junk
	var s1 := Vector3(-15.0, 4.6, 16.0)
	pole(s1.x, s1.z, s1.y)
	strand(s1, Vector3(-24.8, 4.3, 17.6), 1, 0.7)
	strand(s1, Vector3(-24.8, 4.3, 22.8), 1, 0.9)
	strand(s1, low, 3, 0.4)
	strand(s1, Vector3(-7.2, tall, 20.6), 1, 0.5)
	strand(Vector3(14.6, 3.7, -25.2), Vector3(20.4, 3.7, -20.8), 3, 0.4)
	strand(Vector3(20.4, 3.7, -20.8), Vector3(28.0, 3.7, -15.2), 3, 0.5)
	# embers off the coals
	for e: Array in [[-23, -9, 3.0], [-9, 14, 2.6], [10, 12, 3.0], [22, -13, 3.0], [1, -15, 3.2], [-12, 23, 2.8], [24, 22, 3.0], [-28, -30, 3.0], [16, -2, 2.6], [-14, 2, 2.6]]:
		k.fx("embers", e[0], 0.4, e[1], {"scale": e[2], "amount": 0.8})


# ---------------------------------------------------------------- checks of its own

# Two loose props in one place: turned boxes laid over each other, and one's height over the other's.
func _crowded() -> void:
	var all := []
	for q: Dictionary in k.pieces:
		if q["type"] == "prop":
			var s: Vector3 = k.size_of(q["prop"])
			all.append([q["prop"], Vector2(q["pos"][0], q["pos"][2]), Vector2(s.x, s.z) * 0.47, deg_to_rad(q["rot"][1]), q["pos"][1], q["pos"][1] + s.y])
	for i in all.size():
		for j in range(i + 1, all.size()):
			var a: Array = all[i]
			var c: Array = all[j]
			if a[4] + 0.02 > c[5] or c[4] + 0.02 > a[5] or a[1].distance_to(c[1]) > a[2].length() + c[2].length():
				continue
			var apart := false
			for ax: Vector2 in [Vector2.RIGHT.rotated(-a[3]), Vector2.DOWN.rotated(-a[3]), Vector2.RIGHT.rotated(-c[3]), Vector2.DOWN.rotated(-c[3])]:
				var reach := func(t: Array) -> float: return absf(ax.dot(Vector2.RIGHT.rotated(-t[3]))) * t[2].x + absf(ax.dot(Vector2.DOWN.rotated(-t[3]))) * t[2].y
				apart = apart or absf(ax.dot(a[1] - c[1])) > reach.call(a) + reach.call(c)
			if not apart:
				k.said.append("%s and %s in one place at %.1f, %.1f" % [a[0], c[0], a[1].x, a[1].y])
	var kinds := {}
	for a: Array in all:
		kinds[a[0]] = int(kinds.get(a[0], 0)) + 1
	print("%d loose props of %d kinds" % [all.size(), kinds.size()])


func _go() -> void:
	rough = "--rough" in OS.get_cmdline_user_args()
	noise.seed = 66
	k = load("res://tools/new_maps/kit.gd").new("No Refunds", HALF, 1226, {"time": "dusk", "weather": "clear", "backdrop": "hellscape", "mood": "funfair_dusk",
			"ground_color": "#5a4048", "wall_color": "#3a2230"})
	k.floors = high
	_ground()
	_edges()
	_gate()
	_line()
	_carousel()
	_wheel()
	_tents()
	_food()
	_prizes()
	_stage()
	_junk()
	_staff()
	_lamps()
	k.shrine(-11.0, -9.6, SAWDUST)
	_crowded()
	k.finished = true
	k.save("no_refunds")
	load("res://scripts/bg_tasks.gd").finish_all()
	quit()
