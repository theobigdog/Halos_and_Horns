# Tester codes give whole sets (Dec 16, Ted: "the codes to give friends and family their skins aren't working right.
# Things are still locked, and my brother couldn't see his full outfit effect"). For every character with a full-set
# aura: before its code everything past the starters is locked and no aura shows; a code made like
# tools/make_grant_code.gd --sets= (Unlocks.set_items) unlocks its head, upper, lower, set crown, own blessing or flame
# and colour; the Wardrobe's set then goes on untouched (own_outfit swaps nothing, no card locked) and its aura shows.
# Also the Dec 13 codes' troubles: a skin colour folded into a plain card since ("own:<demon>" -> "hellred") and a body
# that moved to a shared figure resolve to today's items instead of vanishing; an item the game doesn't have yet is kept
# (through a save and reload) and granted once an update adds it; pasting a code again picks up what it missed.
#   godot --headless -s res://tests/test_grant_codes.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Progress = preload("res://scripts/progress.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const SetAuras = preload("res://scripts/set_auras.gd")

var failures := 0
var key: CryptoKey
var pub: CryptoKey


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	SaraSet.force_owned = false
	Unlocks.force_all = false
	key = Crypto.new().generate_rsa(2048)   # (a throwaway key, made here and gone with this run)
	pub = CryptoKey.new()
	pub.load_from_string(key.save_to_string(true), true)
	_every_set()
	_pieces_only()
	_old_ids()
	_later()
	_grown_set()
	Unlocks.force_all = null
	print("test_grant_codes: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


func _fresh() -> void:
	Progress.reset_memory()
	Unlocks._pending_seen = null
	for r in ["angel", "demon"]:
		Unlocks.choose_starters(r, Unlocks.STARTERS[r].slice(0, Unlocks.STARTERS_KEPT))


func _code(ids: Array, label := "tester") -> String:
	return Unlocks.make_code(Unlocks.payload(label, ",".join(ids), "2026-12-16"), key)


# The Wardrobe's matching set for `c`, in its own colour.
func _set_outfit(role: String, c: String) -> Dictionary:
	for e in Characters.matching_sets(role):
		if str(e[1]["head"]) == c:
			var o: Dictionary = e[1].duplicate()
			var card := Characters.natural_card(c, role)
			if card != "":
				o["skin"] = card
			return o
	return {}


func _every_set() -> void:
	var n := 0
	for role in ["angel", "demon"]:
		for e in Characters.matching_sets(role):   # (every Wardrobe set, variants like Vesper too)
			var c := SetAuras.aura_of(e[1], role)
			if c == "":
				continue
			n += 1
			_fresh()
			var o := _set_outfit(role, str(e[1]["head"]))
			var ids := Unlocks.set_items(role, str(e[1]["head"]))
			check(SetAuras.aura_of(o, role) == c, "%s: its Wardrobe set is a full set with an aura" % c)
			check(SetAuras.aura_of(Characters.own_outfit(o, role), role) == "", "%s: before a code, its aura is off (pieces locked)" % c)
			check(ids.any(func(i): return str(i).contains(":trail:")), "%s: its code carries its own blessing/flame %s" % [c, ids])
			var res := Unlocks.redeem_code(_code(ids, c), pub)
			check(res[0] and ids.all(func(i): return Unlocks.owns_id(i)), "%s: redeemed, every piece owned (%s)" % [c, res[1]])
			var worn := Characters.own_outfit(o, role)
			var clean := Characters.clean_outfit(o, role)
			check(worn == clean, "%s: the set goes on untouched (%s)" % [c, _diff(clean, worn)])
			var locked := []
			for s in ["head", "upper", "lower", "crown", "trail", "skin"]:
				if Unlocks.card_locked(role, s, o[s], o):
					locked.append(s)
			check(locked.is_empty(), "%s: no Wardrobe card locked %s" % [c, locked])
			check(SetAuras.aura_of(worn, role) == c, "%s: its full-set aura shows" % c)
			check(SetAuras.aura_of(Characters.clean_outfit(worn, role), role) == c,
					"%s: the outfit other games get (the host's clean_outfit) still shows it" % c)
	check(n >= 20, "%d sets with an aura checked" % n)


# What the brother's Dec 13 code was: pieces and crown, no blessing. The aura needs the blessing too, so it stays off.
func _pieces_only() -> void:
	var c := "DoomHerald"
	if not Characters.is_tall(c):
		return
	_fresh()
	var ids := ["angel:head:" + c, "angel:upper:" + c, "angel:lower:" + c, "angel:crown:" + Characters.set_crown(c)]
	Unlocks.redeem_code(_code(ids), pub)
	var o := _set_outfit("angel", c)
	var worn := Characters.own_outfit(o, "angel")
	check(worn["trail"] != o["trail"] and SetAuras.aura_of(worn, "angel") == "",
			"a pieces-and-crown code (Dec 13's) leaves the blessing locked and the aura off")
	check(Unlocks.redeem_code(_code(Unlocks.set_items("angel", c), "again"), pub)[0]
			and SetAuras.aura_of(Characters.own_outfit(o, "angel"), "angel") == c, "a --sets code on top turns it on")


# Ids from the Dec 13 codes that changed since.
func _old_ids() -> void:
	_fresh()
	var twin := ""
	for k in Characters.SKIN_TWINS:
		if str(k).begins_with(Characters.OWN_SKIN) and Unlocks.item("demon:skin:" + str(k)) == {} \
				and Unlocks.item("demon:skin:" + Characters.skin_card(k)) != {}:
			twin = str(k)
			break
	check(twin != "", "a demon's own colour folded into a plain card exists (%s)" % twin)
	var ids := ["demon:skin:" + twin, "angel:body:SquirrelAngel", "demon:body:FrostDemon"]
	var res := Unlocks.redeem_code(_code(ids), pub)
	check(Unlocks.owns_id("demon:skin:" + Characters.skin_card(twin)),
			"'demon:skin:%s' grants today's card %s (%s)" % [twin, Characters.skin_card(twin), res[1]])
	check(["head", "upper", "lower"].all(func(s): return Unlocks.owns_id("angel:%s:SquirrelAngel" % s)),
			"'angel:body:SquirrelAngel' grants his head, upper and lower on the men's figure")
	# (Dec 17: twelve demons made mixable on the men's figure; an old whole-body unlock still covers each piece)
	check(["head", "upper", "lower"].all(func(s): return Unlocks.owns_id("demon:%s:FrostDemon" % s)),
			"'demon:body:FrostDemon' grants his head, upper and lower on the men's figure")
	check(Characters.body_kind("FrostDemon") == "man" and Characters.body_kind("BogBrute") == "BogBrute",
			"the Frost Demon mixes on the men's figure; the Bog Brute keeps his own body")
	check(not Unlocks.redeem_code(_code(ids), pub)[0], "the same code again, nothing left to give: already used")


# A code pasted before the update that brings its item.
func _later() -> void:
	_fresh()
	var later := "angel:crown:_test_later"
	var code := _code(["angel:crown:halo_double", later])
	var res := Unlocks.redeem_code(code, pub)
	check(res[0] and str(res[1]).contains("later update") and not Unlocks.owns_id(later), "an item not in the game yet waits: %s" % res[1])
	var secret := Crypto.new().generate_random_bytes(32)
	var back := Progress.unseal(Progress.seal(Progress.data(), secret), secret)
	check(later in back.get("code_items", []), "it is kept through a save and reload")
	Unlocks._ids[later] = {"id": later, "role": "angel", "kind": "crown", "value": "_test_later", "label": "Later"}
	Unlocks._pending_seen = null   # (the next run, after the update)
	check(Unlocks.owns_id(later) and Progress.data()["code_items"].is_empty(), "the update that adds it grants it, with no new code")
	Unlocks._ids.erase(later)
	_fresh()
	Unlocks.redeem_code(code, pub)
	Unlocks._ids[later] = {"id": later, "role": "angel", "kind": "crown", "value": "_test_later", "label": "Later"}
	Progress.data()["code_items"].clear()   # (as a code used before Dec 16 left it: nothing remembered)
	check(Unlocks.redeem_code(code, pub)[0] and Unlocks.owns_id(later), "pasting a used code again picks up what it missed")
	Unlocks._ids.erase(later)


# A set that got rarer and gained a blessing of its own after people had it (the Master Crafter, Dec 23): its old code,
# the pieces already owned and a saved look all still work; the blessing, and with it the aura and the bonus, come from a
# new code (or a voucher).
func _grown_set() -> void:
	var c := "TheoAngel"
	var own := Unlocks.set_items("angel", c).filter(func(i): return not str(i).contains(":skin:"))   # (his skin is a plain card anyone may have)
	var pieces := Unlocks.set_items("angel", c).filter(func(i): return not str(i).contains(":trail:"))   # (what his code gave until then)
	var LootTable = load("res://scripts/loot_table.gd")
	check(own.size() == 5 and own.all(func(i): return LootTable.TIER_NAMES[LootTable.tier_of(i)] == "Legendary"), "%s: every piece of the set is Legendary %s" % [c, own])
	for how in ["an old code", "a save from before"]:
		_fresh()
		if how == "an old code":
			check(Unlocks.redeem_code(_code(pieces), pub)[0], "%s: a code naming the pieces alone is still taken" % c)
		else:
			var secret := Crypto.new().generate_random_bytes(32)
			var old := Progress.data().duplicate(true)
			old["owned"].append_array(pieces)
			var back := Progress.unseal(Progress.seal(old, secret), secret)
			Progress.data()["owned"].clear()
			Progress.data()["owned"].append_array(back["owned"])
		check(pieces.all(func(i): return Unlocks.owns_id(i)), "%s, %s: head, upper, lower, halo and skin are owned" % [c, how])
		var look := _set_outfit("angel", c)
		look["trail"] = "holy_light"   # (a look saved then: the set with one of the everyday blessings)
		check(Characters.clean_outfit(look, "angel") == look, "...a look saved with them still reads the same")
		var worn := Characters.own_outfit(look, "angel")
		check(["head", "upper", "lower", "crown", "skin"].all(func(s): return worn[s] == look[s]), "...and goes on whole (%s)" % _diff(look, worn))
		check(not Unlocks.owns_id("angel:trail:circuit_block"), "...the new blessing isn't theirs yet")
	check(Unlocks.redeem_code(_code(Unlocks.set_items("angel", c), "new"), pub)[0]
			and SetAuras.aura_of(Characters.own_outfit(_set_outfit("angel", c), "angel"), "angel") == c, "%s: a new --sets code brings the blessing and the aura" % c)


func _diff(a: Dictionary, b: Dictionary) -> String:
	var out := []
	for k in a:
		if str(a[k]) != str(b.get(k)):
			out.append("%s %s -> %s" % [k, a[k], b.get(k)])
	return ", ".join(out)
