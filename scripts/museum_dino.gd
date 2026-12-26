# The dinosaur of museum_pieces.gd, whole, on its hollow plinth.
# STAND-IN: boxes at about the true places. The interface (SIZE, PLINTH, HOLE, owns, material, materials, dress, build, solids) stays.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")

const SIZE := Vector3(14.0, 5.6, 4.0)    # nose toward +x; origin: the plinth's bottom middle
const PLINTH := Vector3(10.0, 1.0, 4.0)
const HOLE := Vector2(0.55, 0.85)        # the ways into the plinth: demons only


static func owns(b: String) -> bool:
	return b.begins_with("md_")


static func material(_b: String) -> Material:
	return null


static func materials() -> Array:
	return []


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass


static func _parts() -> Array:   # [x0, x1, y0, y1, z0, z1, bone?]
	var hx := PLINTH.x * 0.5
	var hz := PLINTH.z * 0.5
	var w := HOLE.x * 0.5
	var out := [[-hx, hx, HOLE.y + 0.03, PLINTH.y, -hz, hz, false]]
	for sg: float in [-1.0, 1.0]:   # a hole in the middle of each end, one in each long side, not opposite each other
		out.append([sg * hx - 0.1 * sg, sg * hx, 0.0, HOLE.y + 0.03, -hz, -w, false])
		out.append([sg * hx - 0.1 * sg, sg * hx, 0.0, HOLE.y + 0.03, w, hz, false])
		var c := 2.4 * sg
		out.append([-hx, c - w, 0.0, HOLE.y + 0.03, sg * hz - 0.1 * sg, sg * hz, false])
		out.append([c + w, hx, 0.0, HOLE.y + 0.03, sg * hz - 0.1 * sg, sg * hz, false])
	for e: Array in [[-6.8, -4.0, 1.6, 2.0, 0.12], [-4.0, -1.6, 2.4, 2.9, 0.2], [-1.6, 2.4, 3.0, 3.5, 0.3], [2.4, 4.2, 3.6, 4.2, 0.22], [4.2, 5.4, 4.2, 4.8, 0.22], [5.4, 7.0, 4.6, 5.5, 0.4]]:
		out.append([e[0], e[1], e[2], e[3], -e[4], e[4], true])
	for x: float in [-1.3, 2.0]:
		for z: float in [-0.7, 0.7]:
			out.append([x - 0.14, x + 0.14, PLINTH.y, 3.0, z - 0.14, z + 0.14, true])
	return out


static func build(k: Dictionary) -> void:
	for p: Array in _parts():
		var a := Vector3(minf(p[0], p[1]), p[2], minf(p[4], p[5]))
		var b := Vector3(maxf(p[0], p[1]), p[3], maxf(p[4], p[5]))
		F.board(FK.s(k, "x_room"), (a + b) * 0.5, b - a, Color(0.85, 0.8, 0.68, 0.88) if p[6] else Color(0.3, 0.08, 0.1, 0.88), 0, 0.004, 0.0)


static func solids() -> Array:
	var out := []
	for p: Array in _parts():
		var b := BoxShape3D.new()
		b.size = Vector3(absf(p[1] - p[0]), p[3] - p[2], absf(p[5] - p[4]))
		out.append([b, Vector3(p[0] + p[1], p[2] + p[3], p[4] + p[5]) * 0.5, false])
	return out
