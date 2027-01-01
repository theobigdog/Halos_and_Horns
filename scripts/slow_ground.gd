# Ground that slows one team (Ted: "make lava/magma etc slow down Angels when they run through it, and then some holy equivalent that slows down
# demons when they go through it"). Lava slows angels: the molten ground, the ground cracked with it, and the lava in a moat. Holy water (holy_water.gd)
# slows demons, whatever they look like just then. Nobody is hurt and nobody is stuck. The paths with lava only in their joints slow nobody: they are
# there to be walked on.
#
# What counts is what your feet are on (a plank, a crate or a bridge over it is dry ground), and for AFTER seconds more: hopping across doesn't spare
# you much, one good leap over a narrow bit does. player.gd slows itself by it and the host lets nobody go faster through it (net_game.gd _mired);
# both ask here. It makes no sound and no splash: a prop that got stuck in holy water must not look any different from a real one.
# The numbers are first guesses; the shares are two Custom rules, "lava_slow" and "holy_slow".
extends RefCounted

const GameRules = preload("res://scripts/game_rules.gd")

const AFTER := 0.5         # s
const EASE := 7.0          # /s: how fast it takes hold and lets go
const REACH := 0.22        # m under your feet
const KINDS := {"lava_pool": "angel", "hell_lava": "angel", "holy_pool": "demon"}   # (ground: which team it slows)
const MOATS := ["lava_moat", "lava_moat_corner"]
const MARK := &"slows"     # on what is solid: [the team, how high up in it, or INF for all of it]


# What an angel grows out of the ground for a moment: every field of Righteous Chains that stands just now (righteous_chains.gd, on every screen).
static var fields: Array = []


# Is this demon held by such chains? (They don't let it fly off.)
static func chained(role: String, feet: Vector3) -> bool:
	return fields.any(func(f) -> bool: return f.takes(role, feet) > 0.0)


# A piece of the map that was just put on it. (`kind`: a ground block's, or a building's.)
static func mark(n: Node, kind: String) -> void:
	if not (KINDS.has(kind) or kind in MOATS):
		return
	var body := n.get_node_or_null("Body")
	if body != null:
		body.set_meta(MARK, [KINDS[kind], INF] if KINDS.has(kind) else ["angel", load("res://scripts/bone_bridge.gd").LAVA_Y + 0.03])


# The share of their speed it takes from somebody of this team whose feet are here (0: dry ground).
static func takes(space: PhysicsDirectSpaceState3D, role: String, feet: Vector3, but := []) -> float:
	var most := 0.0
	for f in fields:
		most = maxf(most, f.takes(role, feet))
	return maxf(most, _ground_takes(space, role, feet, but))


static func _ground_takes(space: PhysicsDirectSpaceState3D, role: String, feet: Vector3, but: Array) -> float:
	if space == null:
		return 0.0
	var share: float = GameRules.f("lava_slow" if role == "angel" else "holy_slow")
	if share <= 0.0:
		return 0.0
	var q := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.3, feet + Vector3.DOWN * REACH, 1, Array(but, TYPE_RID, "", null))
	var hit := space.intersect_ray(q)
	if hit.is_empty() or not (hit["collider"] as Node).has_meta(MARK):
		return 0.0
	var m: Array = (hit["collider"] as Node).get_meta(MARK)
	if m[0] != role or (hit["collider"] as Node3D).to_local(hit["position"]).y > m[1]:
		return 0.0
	return share
