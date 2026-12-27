# A map's loose things dealt anew each round (Dec 26 2026, first for Take a Number, whose three rooms are the same room three times): the props
# of one group ("deal": 1 to 99 in the map file) swap places among themselves, and each may lie up to "stray" m from its spot, turned a little.
# So nobody learns such a room by heart, and nothing in it has an exact place.
# Every screen works it out from the round's seed: nothing is sent, and whoever joins late gets the same. It draws from a generator of its own,
# never main.rng: a map without the key is laid out exactly as before. A prop keeps its number (its place in main.PLACED_PROPS), so whatever
# knows props by number still does. A prop wired to a switch is never dealt (main.gd leaves the group out).
# For whoever makes a map: every spot of a group must have room for every kind in it, `stray` included, and be equally high.
extends RefCounted

const GROUPS := 99
const STRAY := 0.6          # m: as far as a map may ask for
const TURN := 2.0           # how far one turns with it, in radians for each m of stray, either way

const AT := 6               # where [group, stray] sits in an entry of PLACED_PROPS (only dealt ones have it)


# `placed` as this round lays it out. The list itself when nothing in it is dealt.
static func of(placed: Array, seed_value: int) -> Array:
	var groups := {}
	for i in placed.size():
		if placed[i].size() > AT:
			var g: int = placed[i][AT][0]
			if not groups.has(g):
				groups[g] = []
			groups[g].append(i)
	if groups.is_empty():
		return placed
	var out := placed.duplicate()
	var dice := RandomNumberGenerator.new()
	var order := groups.keys()
	order.sort()
	for g: int in order:
		dice.seed = hash([seed_value, g])
		var here: Array = groups[g]
		var from := here.duplicate()
		for i in range(from.size() - 1, 0, -1):
			var j := dice.randi_range(0, i)
			var t: int = from[i]
			from[i] = from[j]
			from[j] = t
		for i in here.size():
			var spot: Array = placed[here[i]]
			var stray: float = spot[AT][1]
			var off := Vector2.from_angle(dice.randf_range(0.0, TAU)) * stray * sqrt(dice.randf())
			var turn := dice.randf_range(-1.0, 1.0) * stray * TURN
			# (the thing moves, what the mapper said of it goes along: may it be taken over, copied)
			var e: Array = placed[from[i]].duplicate()
			e[1] = (spot[1] as Vector3) + Vector3(off.x, 0.0, off.y)
			e[2] = (spot[2] as Vector3) + Vector3(0.0, turn, 0.0)
			out[here[i]] = e
	return out
