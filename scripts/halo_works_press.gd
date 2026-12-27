# The Great Press of the map Halo Works (halo_works_pieces.gd "hw_press"): three floors high, it stamps one halo at a stroke.
# STAND-IN: boxes at the true sizes. The interface stays; the drawing is replaced.
# Origin: the bottom middle. Front +z. Its own gallery goes round it at GALLERY, open at both ends (-x, +x) where the catwalk's bridges arrive.
extends Node3D

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")

const SIZE := Vector3(6.8, 9.6, 5.2)       # with its gallery
const FOOT := Vector2(4.4, 2.8)            # its base on the floor (x, z): 1.2 m high, with the crawl through it
const GALLERY := 4.0                       # the gallery's floor (its top): ring 1.2 m wide round a body 4.4 x 2.8, rail 1.05 m
const DOOR := 1.4                          # the gap in the rail at -x and +x, in the middle of the side
const CRAWL := Vector2(0.55, 0.85)         # demons only: right through the base along x, and out at the front in the middle
const RAM_AT := Vector3(0, 5.2, 0)         # the ram's origin at rest
const STROKE := 1.9                        # m it comes down
const VOICE_AT := Vector3(0, 2.6, 0)

var strokes := 0                           # how often it has begun (for the tests)
var stamping := false


func _ready() -> void:
	add_to_group("great_press")
	set_process(false)


# Its link was switched, either way: one stroke. A stroke under way is never started over.
func stroke() -> void:
	if stamping:
		return
	strokes += 1


static func owns(b: String) -> bool:
	return b.begins_with("hp_")


static func material(b: String) -> Material:
	return FK.material(b)


static func materials() -> Array:
	return []


static func dress(_mi: MeshInstance3D, _b: String) -> void:
	pass


static func build(k: Dictionary) -> void:
	for s: Array in solids():
		F.board(FK.s(k, "x_lacquer"), s[1], (s[0] as BoxShape3D).size, Color(0.3, 0.42, 0.55, 1.0), 0, 0.01, 0.0)


static func ram(k: Dictionary) -> void:
	F.board(FK.s(k, "x_gilt"), Vector3.ZERO, Vector3(2.0, 1.6, 1.6), Color(0.93, 0.7, 0.32, 0.3), 0, 0.02, 0.0)


# [[shape, where, is it glass], ...]
static func solids() -> Array:
	var out := []
	var hx := FOOT.x * 0.5
	var hz := FOOT.y * 0.5
	var c := CRAWL.x * 0.5
	out.append(_box(-hx, hx, 0.0, CRAWL.y, -hz, -c))
	out.append(_box(-hx, -c, 0.0, CRAWL.y, c, hz))
	out.append(_box(c, hx, 0.0, CRAWL.y, c, hz))
	out.append(_box(-hx, hx, CRAWL.y, GALLERY - 0.12, -hz, hz))
	out.append(_box(-SIZE.x * 0.5, SIZE.x * 0.5, GALLERY - 0.12, GALLERY, -SIZE.z * 0.5, SIZE.z * 0.5))
	out.append(_box(-hx, hx, GALLERY, SIZE.y, -hz, hz))
	return out


static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	return [b, Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5]
