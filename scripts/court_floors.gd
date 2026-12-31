# The floors of the sports courts (net_courts.gd, volley_net.gd): how high each lies, and where its flat part ends. In a script of their own,
# because whoever puts something on a map asks for them (hollow_buildings.gd court_floor() and on_court()), and a court that came off the
# disk finished (finished_pieces.gd) hasn't had its building script read.
extends RefCounted

const HIGH := 0.045       # a court's floor...
const SAND_HIGH := 0.07   # ...and a sand court's
const SLOPE := 0.18       # how wide the slope at its edge is
const SLOPE_GYM := 0.16
const SLOPE_SAND := 0.7
# [the court (x, z), to the outside of its lines; floor past the lines; how high it lies; how wide its slope is], in meters
const COURTS := {
	"tennis_court": [Vector2(10.97, 23.77), Vector2(2.3, 3.2), HIGH, SLOPE],
	"badminton_court": [Vector2(6.10, 13.40), Vector2(1.25, 1.5), HIGH, SLOPE],
	"pickle_court": [Vector2(6.10, 13.41), Vector2(1.5, 2.1), HIGH, SLOPE],
	"volley_gym": [Vector2(9.0, 18.0), Vector2(1.7, 1.5), HIGH, SLOPE_GYM],
	"volley_sand": [Vector2(8.0, 16.0), Vector2(2.6, 1.8), SAND_HIGH, SLOPE_SAND],
}


# (0: this one has no floor)
static func floor_y(kind: String) -> float:
	return COURTS[kind][2] if COURTS.has(kind) else 0.0


# Is this spot (x, z from the court's middle, in meters) on its flat floor? `s`: the piece's size.
static func on_floor(kind: String, at: Vector2, s := Vector3.ONE) -> bool:
	if not COURTS.has(kind):
		return false
	var h: Vector2 = flat(kind, s)[0]
	return absf(at.x) <= h.x and absf(at.y) <= h.y


# [half its flat floor (to the top of its slope), how wide the slope is] at size `s`. The slope stays as it is, court and surround share what is left
# (a tiny one: less of it). box: how big a volleyball court is at size 1, from whoever builds it.
static func flat(kind: String, s := Vector3.ONE, box := Vector3.ZERO) -> Array:
	var c: Array = COURTS[kind]
	var half: Vector2 = (c[0] as Vector2) * 0.5 + (c[1] as Vector2)
	var slope: float = c[3]
	if not kind.begins_with("volley_"):
		var full := (half + Vector2.ONE * slope) * Vector2(s.x, s.z)
		slope = minf(slope, minf(full.x, full.y) * 0.3)
		return [full - Vector2.ONE * slope, slope]
	if s.is_equal_approx(Vector3.ONE):
		return [half, slope]
	if box == Vector3.ZERO:
		box = load("res://scripts/hollow_buildings.gd").size(kind)
	var edge := Vector2(box.x, box.z) * 0.5 - half
	var all := Vector2(box.x * s.x, box.z * s.z) * 0.5
	var k := minf(1.0, 0.3 * minf(all.x, all.y) / edge.x)
	return [all - edge * k, slope * k]
