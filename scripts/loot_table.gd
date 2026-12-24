# How a voucher's three choices are rolled (Ted, Dec 16: rarity tiers, duplicates allowed, "pseudo-RNG" so it never feels
# streaky). Pure functions over the catalogue and a player's state, so the game (unlocks.gd), the tests and the simulator
# (tools/sim_vouchers.gd) all run the very same rolls. Every number here is a first guess for the group to test.
#
# Each of the three slots rolls on its own:
#   1. a TIER by TIER_WEIGHTS (45 / 28 / 17 / 8 / 2 out of 100; Ted tried 55 / 27 / 12 / 5 / 1 first), then
#   2. an ITEM in that tier, weighted by `freshness` (things you don't own yet come up more often, a full set less often).
# What keeps it feeling fair rather than streaky:
#   - never the same thing twice in one voucher;
#   - nothing that was in your last few vouchers or that you picked lately (the "recent" memory, RECENT_MAX ids);
#   - a pity timer: if PITY_AFTER - 1 vouchers in a row had nothing Rare or better, this one's last slot is Rare+;
#   - a soft nudge toward three different kinds of thing (a piece, a crown, a blessing...).
# Duplicates are allowed (Ted): owning something already only makes it less likely, never impossible.
#
# Tiers live in loot_tiers.gd (GENERATED from Ted's tier board: tools/make_loot_tiers.py). An item missing from it rolls as
# DEFAULT_TIER, and tests/test_unlocks.gd fails until it has one, so a new skin can't slip in unrated.
extends RefCounted

const LootTiers = preload("res://scripts/loot_tiers.gd")

const TIER_NAMES := ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
const TIER_COLORS := [Color(0.72, 0.72, 0.7), Color(0.35, 0.85, 0.6), Color(0.35, 0.62, 1.0), Color(0.72, 0.45, 1.0), Color(1.0, 0.72, 0.2)]
const TIER_WEIGHTS := [45.0, 28.0, 17.0, 8.0, 2.0]   # Dec 16, Ted: "we can try your odds" (with his 31 Legendaries, 55/27/12/5/1 left a player owning 28% of them after ~200 h; these, 54%)
const DEFAULT_TIER := 1
const RARE := 2                 # "Rare or better" for the pity timer
const PITY_AFTER := 10          # at most this many vouchers in a row without anything Rare or better
const RECENT_MAX := 12          # ids remembered: about your last three vouchers and what you kept from them
const NEW_BIAS := 8.0           # an item you don't own is this many times as likely as one you do (within its tier; 3 left a
                                # fifth of vouchers with nothing new in 1,000 simulated players, 8 about a sixth: Dec 16)
const SAME_KIND := 0.5          # an item of a kind already in this voucher is this much as likely
const FULL_SET := 1.0 / 3.0     # a "body" card (the Infernal Dragon, Krampus...) is a head, an upper and a lower in one, so it is
                                # a third as likely as a card in its tier that gives one of them (Ted, Dec 24)

# What the rolls actually use: the constants above, unless tools/sim_vouchers.gd is trying other numbers.
static var weights: Array = TIER_WEIGHTS.duplicate()
static var new_bias: float = NEW_BIAS
static var pity_after: int = PITY_AFTER


static func tier_of(id: String) -> int:
	return int(LootTiers.TIERS.get(id, DEFAULT_TIER))


static func has_tier(id: String) -> bool:
	return LootTiers.TIERS.has(id)


# "piece" for any head / upper / lower / whole body; otherwise the item's kind ("crown", "trail", "skin").
static func kind_group(id: String) -> String:
	var k := id.get_slice(":", 1)
	return "piece" if k in ["body", "head", "upper", "lower"] else k


# A card's plain share of its tier, before anything about the player: 1.0, or FULL_SET for one that gives a whole body.
static func share(id: String) -> float:
	return FULL_SET if id.get_slice(":", 1) == "body" else 1.0


# How likely an item is within its tier, next to the others there (1.0 = plain).
# `owned`: id -> true for what the player owns. `chosen`: what this voucher already holds.
static func freshness(id: String, owned: Dictionary, chosen: Array) -> float:
	var w := share(id) * (1.0 if owned.has(id) else new_bias)
	for c in chosen:
		if kind_group(str(c)) == kind_group(id):
			w *= SAME_KIND
			break
	return w


# The voucher: up to `n` ids, all different. `ids` is every item there is; `recent` what to keep out if it can;
# `dry` how many vouchers in a row have had nothing Rare or better.
static func roll(ids: Array, owned: Dictionary, recent: Array, dry: int, rng: RandomNumberGenerator, n := 3) -> Array:
	var by_tier := []
	for t in TIER_NAMES.size():
		by_tier.append([])
	for id in ids:
		by_tier[tier_of(str(id))].append(str(id))
	var out := []
	for slot in n:
		var floor_tier := 0
		if slot == n - 1 and dry >= pity_after - 1 and not out.any(func(i): return tier_of(str(i)) >= RARE):
			floor_tier = RARE
		var id := _pick_in(_roll_tier(rng, floor_tier), by_tier, owned, recent, out, rng, floor_tier)
		if id == "":
			break
		out.append(id)
	return out


static func _roll_tier(rng: RandomNumberGenerator, floor_tier := 0) -> int:
	var total := 0.0
	for t in range(floor_tier, weights.size()):
		total += float(weights[t])
	var r := rng.randf() * total
	for t in range(floor_tier, weights.size()):
		r -= float(weights[t])
		if r < 0.0:
			return t
	return weights.size() - 1


# An item from tier `t`; an empty tier (or one emptied by the rules) gives way to the nearest tier that has something,
# never dropping under `floor_tier`. The recent memory is let go only when nothing else is left anywhere.
static func _pick_in(t: int, by_tier: Array, owned: Dictionary, recent: Array, chosen: Array, rng: RandomNumberGenerator, floor_tier: int) -> String:
	var order := [t]
	for d in range(1, TIER_NAMES.size()):
		for u in [t - d, t + d]:
			if u >= floor_tier and u < TIER_NAMES.size():
				order.append(u)
	for strict in [true, false]:
		for u in order:
			var pool: Array = by_tier[u].filter(func(i): return not i in chosen and not (strict and i in recent))
			if not pool.is_empty():
				return _weighted(pool, owned, chosen, rng)
	return ""


static func _weighted(pool: Array, owned: Dictionary, chosen: Array, rng: RandomNumberGenerator) -> String:
	var ws := []
	var total := 0.0
	for id in pool:
		var w := freshness(str(id), owned, chosen)
		ws.append(w)
		total += w
	var r := rng.randf() * total
	for i in pool.size():
		r -= ws[i]
		if r < 0.0:
			return str(pool[i])
	return str(pool[pool.size() - 1])


# After a voucher is rolled and after one is kept: the memory and the pity count, updated in place.
static func remember(recent: Array, ids: Array) -> void:
	for id in ids:
		recent.erase(str(id))
		recent.append(str(id))
	while recent.size() > RECENT_MAX:
		recent.pop_front()


static func next_dry(dry: int, offer: Array) -> int:
	return 0 if offer.any(func(i): return tier_of(str(i)) >= RARE) else dry + 1
