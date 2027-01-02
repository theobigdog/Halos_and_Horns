# Stairway Under Repair (Jan 1 2027; Ted: "somewhat parkour maps"): the stairway to Heaven, closed for maintenance. Sixteen marble landings wind up round
# an open middle, 2.5 m apart, 40 m in all, with lava far below that slows angels and hurts nobody. Three ways up, everybody can take the first:
#   the slow one     scaffold ramps from landing to landing round the outside. No jump in it, props can walk it.
#   the broken one   bits of the old marble stairway straight across the middle, from every other odd landing to the one two up: jumps of 1.3 to 2 m.
#   each side's own  angels: a cloud step every 1.25 m, winding the other way round in the middle; the rose ones lie beside a landing.
#                    demons: three ember vents, each under a hatch in the landing 10 m above it. Between two of them they walk one ramp.
#   godot --headless --path . -s res://tools/new_maps/stairway_under_repair.gd            (to tools/previews; -- --ship writes the game's map)
# +x east, +z south. Corners: 0 south-east, 1 south-west, 2 north-west, 3 north-east, as the ramps go round. Every number is a first guess.
extends SceneTree

const HALF := 30.0
const UP := 2.5                 # from one landing to the next
const LANDINGS := 16
const FLOOR := 0.02           # the marble of the yard
const MID := 11.5               # a landing's middle; it is 9 m square: 7 to 16
const IN := 7.0
const LANE := 14.6              # the ramps' middle line
const CORNER := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
const HATCHES := [4, 9, 14]
const VENTS := [0, 5, 10]       # (each four landings under a hatch; 0 is the ground)
const CLOUD_R := 5.2
const BROKEN := [[1, 5], [5, 5], [9, 4], [13, 4]]   # [from which landing, how many stones]: higher up they lie further apart
const SITE := ["tool_sawhorse", "crate", "tool_paint_white", "halo_stack", "barrel", "med_bucket", "tool_box", "flour_sack", "choir_harp", "tool_anvil", "halo_box",
	"bench", "dungeon/barrel_small", "med_sack", "house_mop_bucket", "acre_urn", "dungeon/stool", "tool_grindstone", "med_workbench", "halloween/lantern_standing"]
var k
var told := []                  # [what, where (the middle of what one stands on), half its width, how thick]


func top(n: int) -> float:
	return n * UP


func corner(n: int) -> Vector2:
	return CORNER[n % 4] * MID


func _initialize() -> void:
	k = load("res://tools/new_maps/kit.gd").new("Stairway Under Repair", HALF, 20270101, {"ceiling": 52, "time": "day", "weather": "clear", "backdrop": "haven",
			"ground_color": "#d8d2cc", "wall_color": "#cfd6e6"})
	_ground()
	_tower()
	_clouds()
	_broken()
	_goods()
	_yard()
	k.shrine(-23.0, 0.0, 0.0)
	k.finished = true
	_headroom()
	k.save("stairway_under_repair")
	quit()


func _ground() -> void:
	k.g("marble", 0, 0, HALF * 2.0, HALF * 2.0, {"y": -0.5 + FLOOR, "thick": 0.5})   # (a little over the map's own ground, or the two fight)
	k.g("lava_pool", 0, 0, 13.2, 13.2, {"y": 0.0, "thick": 0.05})
	for q in 4:
		var d := Vector2.from_angle(PI * 0.5 * q)
		k.g("edge_stone", d.x * 6.75, d.y * 6.75, 13.5, 0.3, {"y": 0.0, "thick": 0.22, "yaw": 90.0 * q + 90.0})
		k.g("border_clouds", d.x * (HALF + 0.6), d.y * (HALF + 0.6), HALF * 2.0 + 2.0, 2.4, {"y": 0.0, "thick": 3.4, "yaw": 90.0 * q + 90.0})
	k.starts(Vector2(0, 24.5), Vector2(0, -24.5))


func _tower() -> void:
	for n in range(1, LANDINGS + 1):
		var c := corner(n)
		_landing(c, n, 1 if n in HATCHES else 0)
	# the last one is four times as large, with the gates on it
	for e: Array in [[9.01, 0.0], [0.0, 9.01], [9.01, 9.01]]:
		_landing(corner(LANDINGS) + Vector2(e[0], e[1]), LANDINGS, 0)
	k.b("pearly_gates", 16.0, 18.6, 180.0, {"y": top(LANDINGS), "loose": true})
	for n in LANDINGS:
		var mid: Vector2 = (corner(n) + corner(n + 1)).normalized() * LANE
		k.b("sr_ramp", mid.x, mid.y, [180.0, 90.0, 0.0, 270.0][n % 4], {"y": top(n), "loose": true})
	for n: int in VENTS:
		k.b("ember_vent", corner(n).x, corner(n).y, 45.0 if n % 2 == 0 else 135.0, {"y": maxf(top(n), FLOOR), "loose": true})
	# scaffolding up the outside of every corner
	for q in 4:
		for lv in 4:
			k.b("sr_scaffold", CORNER[q].x * MID, CORNER[q].y * 17.05, 0.0, {"y": lv * 10.0 - 0.52, "loose": true})
			k.b("sr_scaffold", CORNER[q].x * 17.05, CORNER[q].y * MID, 90.0, {"y": lv * 10.0 - 0.52, "loose": true})
	# what is left of the golden railing: a length or two on every landing, all of it at the top. (None beside the end of a ramp:
	# it stands 10 cm inside the ramp's width, and a workbench stuck there. One side lies 6 mm lower: where two meet, their tops would lie in one plane.)
	for n in range(1, LANDINGS):
		var s: Vector2 = CORNER[n % 4]
		for i: int in [[0, 1], [0], [1], [0]][(n * 3) % 4]:
			k.b("gilt_balustrade", s.x * (MID + i * 3.0), s.y * 15.75, 0.0, {"y": top(n), "loose": true})
		for i: int in [[0], [0, 1], [1], [0]][(n * 5 + 1) % 4]:
			k.b("gilt_balustrade", s.x * 15.75, s.y * (MID + i * 3.0), 90.0, {"y": top(n) - 0.006, "loose": true})
	for i in 6:
		k.b("gilt_balustrade", 24.75, 8.5 + i * 3.0, 90.0, {"y": top(LANDINGS) - 0.006, "loose": true})
		k.b("gilt_balustrade", 8.5 + i * 3.0, 24.75, 0.0, {"y": top(LANDINGS), "loose": true})


func _landing(c: Vector2, n: int, look: int) -> void:
	k.b("sr_landing", c.x, c.y, 0.0, {"y": top(n) - 0.5, "look": look, "loose": true})
	told.append(["landing %d" % n, Vector3(c.x, top(n), c.y), Vector2(4.5, 4.5), 0.5])


# One every eighth of a turn, against the ramps' way round: so each even landing has one beside it at its own height (a rose one).
func _clouds() -> void:
	for j in range(1, LANDINGS * 2 + 1):
		var a := deg_to_rad(45.0 - 45.0 * j)
		var at := Vector2.from_angle(a) * CLOUD_R
		k.b("cloud_step", at.x, at.y, -rad_to_deg(a), {"y": j * UP * 0.5 - 0.8, "look": 1 if j % 4 == 0 else 0, "loose": true})
		told.append(["cloud %d" % j, Vector3(at.x, j * UP * 0.5, at.y), Vector2(1.3, 1.3), 0.95])


func _broken() -> void:
	for e: Array in BROKEN:
		var from: Vector2 = CORNER[int(e[0]) % 4] * IN
		var way := -from.normalized()
		var long := from.length() * 2.0
		var n: int = e[1]
		var gap := (long - n * 2.4) / (n + 1)
		var rise := (UP * 2.0 - n * 0.4) / (n + 1)
		for i in n:
			var at := from + way * (gap + 1.2 + i * (2.4 + gap))
			var low := top(e[0]) + rise * (i + 1) + 0.4 * i
			k.b("sr_flight", at.x, at.y, rad_to_deg(atan2(-way.y, way.x)), {"y": low - 1.0, "look": (i + int(e[0])) % 3, "loose": true})
			told.append(["stone %d of %d" % [i, e[0]], Vector3(at.x, low + 0.4, at.y), Vector2(1.0, 1.0), 1.2])
		print("from landing %d: %d stones, gaps of %.2f m, %.2f m up each" % [e[0], n, gap, rise])


# Nobody may hit their head on the way: 2 m of air over everything one stands on. (A hatch is meant to be passed.)
func _headroom() -> void:
	for a: Array in told:
		for b: Array in told:
			if is_same(a, b) or (str(a[0]).begins_with("landing") and str(b[0]).begins_with("landing")):
				continue
			var d: Vector3 = b[1] - a[1]
			var slab := str(a[0]).begins_with("landing") or str(b[0]).begins_with("landing")
			if (absf(d.x) < a[2].x + b[2].x and absf(d.z) < a[2].y + b[2].y if slab else Vector2(d.x, d.z).length() < 2.8) and d.y > -0.3 and d.y - b[3] < 2.0:
				k.said.append("%s has only %.2f m over it: %s" % [a[0], d.y - b[3], b[0]])


# Props on every landing: along its two inner sides, in its outer corner, and in its middle where nothing else is. Never where the ramps, the stones or the
# clouds come in. (u, v: metres from its middle, outward; v along the side the ramp goes off on)
const SPOTS := [[-3.5, -0.9], [-0.9, -3.5], [-3.4, 1.0], [1.0, -3.4], [3.5, 3.5], [-1.9, -1.9], [3.6, -2.9], [-2.9, 3.6]]
const MIDDLE := [[0.5, -0.6], [-0.7, 0.7], [0.9, 0.9]]

func _goods() -> void:
	var at := 0
	for n in range(1, LANDINGS):
		var s: Vector2 = CORNER[n % 4]
		var spots := SPOTS.slice(0, 6) + ([] if n in HATCHES or n in VENTS else MIDDLE.slice(0, 1 + n % 3))
		for i in spots.size():
			if n % 2 == 1 and i == 5 or (n + i) % 7 == 0:
				continue   # (some stay empty: no pattern to learn)
			var p: Vector2 = corner(n) + Vector2(spots[i][0] * s.x, spots[i][1] * s.y)
			k.prop(SITE[at % SITE.size()], p.x + k.rng.randf_range(-0.15, 0.15), p.y + k.rng.randf_range(-0.15, 0.15), -1.0, top(n))
			at += 7
	for e: Array in [[8.4, 10.5], [10.2, 8.6], [12.4, 11.6], [18.3, 8.4], [20.6, 10.0], [22.9, 8.6], [22.6, 12.4], [18.0, 12.2], [8.8, 13.6], [8.6, 21.0], [23.5, 16.4], [23.4, 22.8]]:
		k.prop(SITE[at % SITE.size()], e[0], e[1], -1.0, top(LANDINGS))
		at += 7


# The yard round the foot of it: what the builders brought and what came down.
func _yard() -> void:
	k.b("sr_sign", 6.0, 20.6, 20.0, {"look": 0})
	k.b("sr_sign", -7.0, -20.5, 200.0, {"look": 1})
	k.b("sr_sign", 20.8, -3.5, 75.0, {"look": 2})
	k.b("cloud_cottage", -20.8, -20.8, 45.0)
	k.b("cumulus_puff", 24.5, 24.0, 30.0)
	k.b("cumulus_puff", 25.0, -14.0, 200.0, {"look": 1})
	k.b("cumulus_puff", -25.5, 12.0, 90.0)
	for e: Array in [[-20.5, 21.0, 30.0, 0], [-17.6, 23.6, 75.0, 2], [21.5, -22.0, 10.0, 1], [18.2, -24.0, 130.0, 0]]:   # (old treads, lying where they fell)
		k.b("sr_flight", e[0], e[1], e[2], {"y": -0.62, "look": e[3]})
	for e: Array in [[-24.0, 24.5, 90.0], [24.6, -24.5, 0.0], [24.6, 4.5, 90.0], [-9.5, 25.5, 0.0], [9.5, -25.5, 0.0]]:
		k.b("garden_pier", e[0], e[1], e[2])
	for e: Array in [[12.0, 23.5], [-12.5, 22.0], [-14.0, -23.0], [14.0, -21.8], [23.5, 10.0], [22.5, -9.0], [-23.5, 7.0], [-22.5, -9.5]]:
		k.around(SITE.slice(0, 5) if int(e[0]) % 2 == 0 else SITE.slice(5, 10), e[0], e[1], 0.5, 3.6)
	k.around(["bench", "acre_urn", "med_workbench", "crate", "halo_stack"], 0.0, 9.9, 0.5, 2.6)
	k.around(["tool_grindstone", "barrel", "tool_sawhorse", "flour_sack"], 0.0, -9.9, 0.5, 2.6)
	k.around(["choir_harp", "crate", "med_sack", "tool_box"], 10.0, 0.0, 0.5, 2.6)
	k.around(["dungeon/barrel_small", "halo_box", "tool_anvil"], -10.0, 0.0, 0.5, 2.6)
