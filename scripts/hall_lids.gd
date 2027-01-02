# How high it goes up inside a hall that is shut all round (Ted, Jan 1 2027: somebody teleported onto the roof of Well Done and was never
# brought back). The invisible ceiling over such a map is higher than the hall's own, so there is a roof in between that nobody may stand on,
# and a strip of floor outside its walls. Which built-in maps are shut, and how high the air in them goes over every half metre of floor, is
# felt out once by tools/new_maps/lids.gd and kept in hall_lids_of.gd: nothing is worked out while a map loads.
# An open map has none: on its roofs one may stand, somebody who flies gets there as well.
extends RefCounted

const CELL := 0.5       # m: a square of the grid
const STEP := 0.1       # m: what a height is counted in
const ABOVE := 0.15     # m: feet may be this far over the highest air found there (a demon's middle fitted there, with 0.2 m round it)
const OUT := 0.6        # m over the air of the squares round about as well: they are up on the roof

var n := 0              # squares along a side
var half := 0.0
var _up := PackedByteArray()   # over each square: 0 no way in, else 1 + how high in STEPs


# The one of the map called `named`, this big and with its ceiling there. null: it is open, or not one of ours.
static func of(named: String, size: float, ceiling: float) -> RefCounted:
	var all: Dictionary = (load("res://scripts/hall_lids_of.gd") as GDScript).get_script_constant_map()["LIDS"]
	var l: Array = all.get(named, [])
	if l.is_empty() or absf(float(l[0]) - size) > 0.01 or absf(float(l[1]) - ceiling) > 0.01:
		return null
	var out = load("res://scripts/hall_lids.gd").new()
	out.half = size
	out.n = ceili(size * 2.0 / CELL)
	out._up = Marshalls.base64_to_raw(l[2]).decompress(out.n * out.n, FileAccess.COMPRESSION_DEFLATE)
	return out if out._up.size() == out.n * out.n else null


func _at(i: int, k: int) -> float:
	var v := _up[k * n + i] if i >= 0 and k >= 0 and i < n and k < n else 0
	return (v - 1) * STEP if v > 0 else -INF


# The highest air inside over this spot, -INF where the hall doesn't reach.
func top(x: float, z: float) -> float:
	return _at(floori((x + half) / CELL), floori((z + half) / CELL))


# May somebody's feet be put down here?
func inside(p: Vector3) -> bool:
	return p.y <= top(p.x, p.z) + ABOVE


# Up on the roof, or outside its walls? (Only when the squares round about say so too: whoever leans on a wall is still in.)
func outside(p: Vector3) -> bool:
	var i := floori((p.x + half) / CELL)
	var k := floori((p.z + half) / CELL)
	for a in range(-1, 2):
		for b in range(-1, 2):
			if p.y <= _at(i + a, k + b) + OUT:
				return false
	return true


# The nearest spot to `p` on the way back to `from` (who is inside) that the hall reaches; `p` itself if it does.
func pull_in(p: Vector2, from: Vector2) -> Vector2:
	var steps := ceili(p.distance_to(from) / (CELL * 0.5))
	for i in steps:
		var q := p.lerp(from, float(i) / steps)
		if top(q.x, q.y) > -INF:
			return q
	return from
