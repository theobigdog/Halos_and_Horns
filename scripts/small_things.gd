# The hand-built things that were props till Dec 20 and are too small to be one (PropLib.SMALL): an apple, a coconut,
# the toy sifter and shovel. Scenery now: "building" kinds of the same names, looking just as the prop
# did (the size it was grown to), solid by the prop's own box. (Models of that size are the catalog's: kind "structure".)
extends RefCounted

const KINDS := ["apple", "coconut", "sandbox_sifter", "sandbox_shovel",
		"fruit_coconut_green", "fruit_coconut_brown", "fruit_coconut_shelled", "fruit_coconut_half", "fruit_coconut_green_half", "fruit_watermelon_slice", "fruit_pineapple", "fruit_mango", "fruit_mango_cut",
		"fruit_banana", "fruit_banana_green", "fruit_banana_hand", "fruit_banana_hand_green", "fruit_banana_scale",   # (Dec 23: tropical_fruit.gd SMALL)
		"sport_racket_tennis", "sport_racket_badminton", "sport_paddle_pickle", "sport_paddle_pong", "sport_ball_can",   # (Dec 25: net_gear.gd SMALL)
		"snowball", "snowball_big"]   # (Dec 26: not small, but no props either: PropLib.HEAPED)
const BALLS := {"snowball": 0.35, "snowball_big": 0.58}   # m, their radius (classic_props.gd)


static func _lib() -> GDScript:
	return load("res://scripts/prop_library.gd")


static func size(kind: String) -> Vector3:
	var lib := _lib()
	return lib.dims_of(lib.TYPES[kind])


static func make(kind: String) -> Node3D:
	var lib := _lib()
	var root := Node3D.new()
	root.name = "SmallThing"
	root.add_child(lib.make_visual(kind))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	if BALLS.has(kind):
		cs.shape = _ball(BALLS[kind])
	else:
		cs.shape = lib.make_shape(kind)
		cs.position.y = size(kind).y * 0.5
	body.add_child(cs)
	root.add_child(body)
	return root


# A ball in its drift, solid as it looks: round on top, no wider than the drift at its foot (finish_street.gd snowball).
static func _ball(r: float) -> ConvexPolygonShape3D:
	r *= 0.978
	var pts := PackedVector3Array()
	for j in 16:
		var way := Vector3(cos(TAU * j / 16.0), 0, sin(TAU * j / 16.0))
		pts.append(way * r * 0.94)
		for deg: float in [-20.0, 8.0, 34.0, 58.0, 78.0]:
			pts.append(way * r * cos(deg_to_rad(deg)) + Vector3(0, r * (0.82 + sin(deg_to_rad(deg))), 0))
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	return s
