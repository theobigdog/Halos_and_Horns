# What a good game of Whack-an-Imp is worth (Ted: "If you do well on the Whack-A-Demon, maybe give some sort of bonus to that player"): so many bonks
# while blindfolded, and that angel begins the hunt with a power-up, for a while. Theirs alone. Practice gives it itself; online the host does
# (net_game.gd t_bonks), once a round and only as the hunt begins.
# First guesses, all of it. The Custom rule "bonk_bonus" makes it longer, shorter or nothing.
extends RefCounted

const GameRules = preload("res://scripts/game_rules.gd")

const PRIZES := [[20, "quick_run"], [40, "quick_throw"]]   # bonks in a wait of WAIT seconds -> what they are worth
const WAIT := 30.0        # s (a longer wait asks for more, a shorter one for fewer)
const SECONDS := 10.0
const FEWEST := 5
const LONGEST := 60.0     # s: a game takes no more from a host


static func seconds() -> float:
	return SECONDS * GameRules.f("bonk_bonus")


static func goal(i: int, wait: float) -> int:
	return maxi(roundi(PRIZES[i][0] * wait / WAIT), FEWEST * (i + 1))


# The power-ups somebody has earned.
static func earned(bonks: int, wait: float) -> Array:
	var out := []
	for i in PRIZES.size():
		if bonks >= goal(i, wait) and seconds() > 0.0:
			out.append(PRIZES[i][1])
	return out


# What to go for next: [bonks, power-up], or empty.
static func next(bonks: int, wait: float) -> Array:
	for i in PRIZES.size():
		if bonks < goal(i, wait) and seconds() > 0.0:
			return [goal(i, wait), PRIZES[i][1]]
	return []
