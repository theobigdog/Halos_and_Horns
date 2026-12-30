# How each kind of ball bounces (Sara, Dec 29: "All balls ... should bounce up and down. The height to which they bounce should diminish with every
# bounce, like it does in real life").
#
# Till then only a shove made a volleyball or a beach ball hop, a basketball rolled off without ever leaving the floor, and whoever was disguised as a ball
# came down dead from any jump: one that bounced was real. Now one table says it for the loose ball, a practice bot's, a disguised player's and a decoy's:
#   knock.gd             the ball itself, and with it the stand-in that a player without a key pressed goes along with (shoved.gd)
#   player.gd, minion.gd the same law while they steer themselves
#   remote_player.gd     draws what comes in from others between two words as the arc it was, down to the floor
#   net_game.gd          the host: as high as the ball bounces, and no higher
#   knock_heard.gd       the thuds of somebody seen from outside
#
# A ball keeps the same share of its speed at every touch, so every bounce is lower than the last by the same share (`keeps` squared). The shares are the
# real balls' (what the rules of each game ask of a ball let fall on its court); a beach ball falls slowly as well, being mostly air. All first guesses.
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
const GameRules = preload("res://scripts/game_rules.gd")

const GRAVITY := 16.0        # (knock.gd's)
const LEAST := 0.9           # m/s onto the floor: slower than that and it stays down, and rolls (first guess)

# keeps: share of its speed it comes up with again      pull: share of gravity it falls with          most: m/s it falls at most (the air holds it)
# lift: a shove pops it up by this share of its speed along the ground                                 spread: radians either side of the shove it may go off
# top: m/s along the ground a shove gives it at most    air: share of that lost a second in the air   grip: share of it kept at each touch   wall: ...and off a wall
const KINDS := {
	"basketball": {"keeps": 0.82, "pull": 1.0, "most": 13.0, "lift": 0.5, "spread": 0.0, "top": 12.0, "air": 0.05, "grip": 0.93, "wall": 0.7},   # (a bounce of 1 m, then 67 cm, 45, 30)
	"tennis": {"keeps": 0.74, "pull": 1.0, "most": 13.0, "lift": 0.6, "spread": 0.0, "top": 12.0, "air": 0.1, "grip": 0.9, "wall": 0.65},          # (55, 30, 16)
	"pickleball": {"keeps": 0.64, "pull": 0.95, "most": 10.0, "lift": 0.6, "spread": 0.0, "top": 10.0, "air": 0.25, "grip": 0.88, "wall": 0.55},   # (41, 17, 7: light plastic with holes)
	"volleyball": {"keeps": 0.76, "pull": 0.9, "most": 10.0, "lift": 0.6, "spread": 0.4, "top": 8.0, "air": 0.2, "grip": 0.9, "wall": 0.7},        # (58, 33, 19)
	"beach": {"keeps": 0.72, "pull": 0.5, "most": 5.0, "lift": 0.55, "spread": 0.6, "top": 6.5, "air": 0.5, "grip": 0.92, "wall": 0.75},           # (52, 27, 14, and all of it slowly)
	"shuttlecock": {"keeps": 0.35, "pull": 1.0, "most": 40.0, "lift": 0.55, "spread": 0.6, "top": 6.5, "air": 0.5, "grip": 1.0, "wall": 0.75},      # (no ball: as before)
}


# Does it bounce at all? (PropLib.TYPES "bouncy": one of KINDS)
static func bounces(t: String) -> bool:
	return PropLib.TYPES.get(t, {}).has("bouncy")


static func of(t: String) -> Dictionary:
	return KINDS[PropLib.TYPES[t]["bouncy"]]


# m/s2 it falls with (the Custom rule holds for it as for whoever is disguised as one).
static func pull(t: String) -> float:
	return GRAVITY * float(of(t)["pull"]) * GameRules.f("gravity")


# How fast it goes up (or down: minus) `secs` s on, in the air.
static func falls(t: String, v: float, secs: float) -> float:
	return maxf(v - pull(t) * secs, minf(v, -float(of(t)["most"])))


# It was going at `v` (down is minus), and `down` m further on is the floor: how hard it lands...
static func lands(t: String, v: float, down: float) -> float:
	return minf(sqrt(v * v + 2.0 * pull(t) * maxf(down, 0.0)), maxf(-v, float(of(t)["most"])))


# ...and how fast it comes up again after that (0: it stays down).
static func up_again(t: String, hits: float) -> float:
	return hits * float(of(t)["keeps"]) if hits >= LEAST else 0.0


# m/s that a slope which faces `n` takes it down at anyway (minus; 0: a level floor, or it goes up there): it bounces by what it lands harder than that.
static func along(v: Vector3, n: Vector3) -> float:
	return minf(-(v.x * n.x + v.z * n.z) / n.y, 0.0) if n.y > 0.5 and n.y < 0.99 else 0.0


# In the air it went along at `was`, and goes at `now` in the next moment: it has run into a wall, hard enough to be heard (knock.gd bounce_off).
const WALL := 1.5            # m/s
static func hits_a_wall(was: Vector3, now: Vector3) -> bool:
	var fast := Vector2(was.x, was.z)
	var then := Vector2(now.x, now.z)
	return fast.length() > WALL and then.length() < fast.length() and (fast - then).length() > fast.length() * 0.5 + 0.3


# As high as it bounces after coming down `from` m.
static func height(t: String, from: float) -> float:
	var up := up_again(t, lands(t, 0.0, from))
	return up * up / (2.0 * pull(t))


# A shove sends it off along the floor at `kick` m/s: as far as it gets on the level, and how long that takes. It loses less in the air than rolling.
static func farthest(t: String, kick: float, roll: float) -> Array:
	var k := of(t)
	var g := pull(t)
	var v := minf(kick, float(k["top"]))
	var up := lift_most(t, v)
	var far := 0.0
	var secs := 0.0
	while up > 0.0 and secs < 60.0:
		var air := 2.0 * up / g
		far += v * air
		secs += air
		v *= float(k["grip"])
		up = up_again(t, up)
	return [far + v * v / (2.0 * roll), secs + v / roll]


static func lift_most(t: String, kick: float) -> float:
	var k := of(t)
	return minf(kick, float(k["top"])) * float(k["lift"]) * 1.3   # (knock.gd wild)
