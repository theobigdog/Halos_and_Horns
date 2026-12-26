# More of museum_pieces.gd's rooms: the great hall's stair, its balcony, the shut front doors and the loading door.
# STAND-IN: boxes at the true sizes. The interface stays; the drawing is replaced.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")

const STAIR := Vector3(7.5, 5.0, 1.8)    # 20 steps of 0.2 x 0.3 m and a landing 1.5 m long at 4.0; its open side toward +z has a rail, its back stands against the balcony's edge
const STAIR_LOOKS := ["Rising to the left", "Rising to the right"]
const DEEP := 3.0                        # a balcony's floor, wall (-z) to front (+z)
const THICK := 0.3                       # its top at 0.3, its underside at 0
const DOOR_LOOKS := ["Front doors, shut", "Loading door, rolled steel, shut"]
const DOORS := Vector3(3.6, 3.4, 0.2)    # back at z 0


static func stair_solids(look: int) -> Array:
	var sg := -1.0 if look == 0 else 1.0
	var hx := STAIR.x * 0.5
	var hz := STAIR.z * 0.5
	var pts := []
	for z: float in [-hz, hz]:           # one slope over the steps, smooth to walk
		for p: Vector2 in [Vector2(-hx - 0.3, 0.0), Vector2(-hx, 0.2), Vector2(-hx + 5.7, 4.0), Vector2(hx, 4.0), Vector2(hx, 0.0)]:
			pts.append(Vector3(maxf(p.x, -hx) * sg, p.y, z))
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array(pts)
	var out := [[c, Vector3.ZERO, false]]
	for i in 5:                          # the rail: a stepped wall
		var x0 := -hx + 1.2 * i
		out.append(_solid(minf(x0 * sg, (x0 + 1.2) * sg), maxf(x0 * sg, (x0 + 1.2) * sg), 0.0, 0.2 + 0.8 * i + 1.3, hz - 0.1, hz))
	out.append(_solid(minf((-hx + 6.0) * sg, hx * sg), maxf((-hx + 6.0) * sg, hx * sg), 0.0, 4.95, hz - 0.1, hz))
	return out


static func stair(k: Dictionary, look: int) -> void:
	var sg := -1.0 if look == 0 else 1.0
	for i in 20:
		_box(k, Vector3((-STAIR.x * 0.5 + 0.3 * i + 0.15) * sg, 0.1 * (i + 1), 0.0), Vector3(0.3, 0.2 * (i + 1), STAIR.z - 0.2), Color(0.86, 0.8, 0.68))
	_box(k, Vector3(3.0 * sg, 2.0, 0.0), Vector3(1.5, 4.0, STAIR.z - 0.2), Color(0.86, 0.8, 0.68))
	for s: Array in stair_solids(look):
		if s[0] is BoxShape3D:
			_box(k, s[1], s[0].size, Color(0.1, 0.2, 0.45))


static func balcony(k: Dictionary, w: float) -> void:
	_box(k, Vector3(0, THICK * 0.5, 0), Vector3(w, THICK, DEEP), Color(0.86, 0.8, 0.68))


static func balcony_solids(w: float) -> Array:
	return [_solid(-w * 0.5, w * 0.5, 0.0, THICK, -DEEP * 0.5, DEEP * 0.5)]


static func doors(k: Dictionary, look: int) -> void:
	_box(k, Vector3(0, DOORS.y * 0.5, DOORS.z * 0.5), DOORS, [Color(0.1, 0.2, 0.45), Color(0.5, 0.52, 0.55)][look])


static func doors_solids(_look: int) -> Array:
	return [_solid(-DOORS.x * 0.5, DOORS.x * 0.5, 0.0, DOORS.y, 0.0, DOORS.z)]


static func _box(k: Dictionary, c: Vector3, s: Vector3, col: Color) -> void:
	F.board(FK.s(k, "x_room"), c, s, Color(col.r, col.g, col.b, 0.88), 0, 0.004, 0.0)


static func _solid(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5, false]
