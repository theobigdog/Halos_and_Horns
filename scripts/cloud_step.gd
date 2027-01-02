# Who the two pieces of the sky maps are there for (Ted, Dec 31: "Clouds you can land on as an Angel, but not a Demon", and something for the demons beside it).
#
#   a cloud step   is solid for an angel's body and air for everything else: a demon, whatever it looks like (in an angel's skin too: it gives itself away
#                  there, and that is meant), a decoy, a loose prop, anything thrown. So a prop never lies on one, and nothing on one can prove what it is.
#   an ember vent  throws up a demon in their own body, as a bouncy pad does, and a decoy that looks like one. A disguise it leaves where it is, and a real
#                  prop too: on a vent they are alike. An angel gets nothing.
#
# A cloud is on a layer of its own and only angels feel it: their own game (player.gd set_role) and the host, who asks the same of whoever it judges
# (net_game.gd _as). The looks of both are in sky_pieces.gd. The numbers are first guesses.
extends RefCounted

const LAYER := 1 << 23
const VENT := 18.4         # m/s: bouncy.gd BOUNCE_VELOCITY, about 13 m up
const VENT_ROUND := 0.9    # m from its middle...
const VENT_OVER := 0.35    # ...and over its foot: that is standing on it
const LIFT_LOOK := 12.0    # m: no cloud is thicker than this

static var vents: Array[Vector3] = []   # where the map has them (main.gd load_map)


# What somebody of this team feels besides everything else.
static func feels(role: String) -> int:
	return LAYER if role == "angel" else 0


static func on_vent(feet: Vector3) -> bool:
	return vents.any(func(v: Vector3) -> bool: return Vector2(feet.x - v.x, feet.z - v.z).length() < VENT_ROUND and absf(feet.y - v.y) < VENT_OVER)


# Does a prop a map puts here lie on a cloud step? Then it has to come down as the round begins like everything that isn't an angel, "Fixed in place" or
# not: one that stayed up there would be proof that it is real. (`steps`: the map's cloud_step pieces; their flat lies at sky_pieces.gd TOP.)
static func bears(steps: Array, at: Vector3) -> bool:
	for p: Dictionary in steps:
		var k: Array = p.get("size", [1, 1, 1])
		var turn: Array = p.get("rot", [0, 0, 0])
		var of := Transform3D(Basis.from_euler(Vector3(deg_to_rad(turn[0]), deg_to_rad(turn[1]), deg_to_rad(turn[2]))), Vector3(p["pos"][0], p["pos"][1], p["pos"][2]))
		var q: Vector3 = of.affine_inverse() * at
		if absf(q.x) < 1.75 * k[0] and absf(q.z) < 1.45 * k[2] and q.y > -0.1 and q.y < 0.8 * k[1] + 0.3:
			return true
	return false


# Whom a vent throws: demons as themselves. (Their looks don't matter to it, an angel's skin is a demon's own body still.)
static func takes(role: String, form: String) -> bool:
	return role == "demon" and form == ""


# The top of the cloud a body `tall` m high with its feet here is in (somebody caught in one, who is an angel now); -INF: it is in none.
static func top_of(space: PhysicsDirectSpaceState3D, feet: Vector3, tall: float) -> float:
	var body := CapsuleShape3D.new()
	body.radius = 0.2
	body.height = maxf(tall - 0.1, 0.4)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.transform.origin = feet + Vector3.UP * (tall * 0.5 + 0.03)
	q.collision_mask = LAYER
	var top := -INF
	for hit: Dictionary in space.intersect_shape(q, 8):
		var skip: Array[RID] = []
		for i in 8:   # (others over it don't count)
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(feet + Vector3.UP * LIFT_LOOK, feet, LAYER, skip))
			if down.is_empty():
				break
			if down["rid"] == hit["rid"]:
				top = maxf(top, down["position"].y)
				break
			skip.append(down["rid"])
	return top
