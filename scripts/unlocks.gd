# What there is to own, what you own, and what you may wear (Ted, Dec 13, v0.13.0). progress.gd keeps the numbers and
# the sealed save; the menus show it (voucher_panel.gd, menu_wardrobe.gd).
#
# An item is "<team>:<kind>:<value>", one of:
#   body   a linked body: head, upper and lower together, ONLY for a skin on a body of its own (no Characters.TALL_FIGURE
#          entry: Krampus, the Elementals, the Gargoyle...), whose pieces can't mix with anyone else's;
#   head / upper / lower   one piece of a skin on a shared body (men's, women's, skeletons', the starter bodies);
#   crown  a halo or horns;  trail  a blessing or demon flame;  skin  a skin colour (a Skin tab card).
# Ted: winning a linked set does NOT bring its crown, blessing, flame or colour; those are unlocks of their own.
# Free for everyone: "No Halo" and "natural" (a head's own colour). The owner-only set is never an item: its own PC
# check decides it, as before, and nothing here (vouchers, codes) ever names or offers it.
#
# Everyone starts with two full sets PER TEAM, dealt at random (Ted, Dec 17: "Instead of letting the first time player
# choose their 2 skins for each team, they should just randomly be given 2 from each"; v0.14.0 had a picker, now gone):
# deal_starters() gives a team the random sets it lacks, from Novice, Sentinel, Pilgrim, Herald and Scamp, Brawler, Cultist,
# Trickster, each with its own crown, blessing or flame and colour (STARTER_KITS). Sets already owned stay (players from
# v0.13.0-v0.13.8 own one a team and are dealt one more; nobody is dealt over what they have). The first set dealt is the
# "home" look: anything you wear that you don't own falls back to it (owned_outfit).
#
# Vouchers (loot_table.gd): three different things by rarity tier, duplicates allowed, with a no-repeat memory and a
# pity timer. A duplicate kept is counted ("copies"): for Steam's inventory later (tools/make_steam_itemdefs.gd).
# A special voucher (Progress.give_choice) is one single piece the player picks from all there is (pick_choice).
#
# Headless runs (the tests) and the `-s` tools see everything unlocked, so nothing they check changes.
#
# Tester codes (Ted): "HHV1|<label>|<item ids, or all>|<date>" signed with the update key (the private half never
# leaves Ted's PC: tools/make_grant_code.gd reads it only when he runs it). The game checks the signature with the
# public key in update_key.gd. The "HHV1|" start means a code's signature can never pass for an update's (the updater
# signs a statement starting "Halos & Horns update"), and the other way round. A code grants its items once.
extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const SaraSet = preload("res://scripts/sara/sara_set.gd")
const Progress = preload("res://scripts/progress.gd")
const UpdateKey = preload("res://scripts/update_key.gd")

const KINDS := ["body", "head", "upper", "lower", "crown", "trail", "skin"]
const KIND_LABELS := {"body": "Whole body", "head": "Head", "upper": "Upper body", "lower": "Lower body",
		"crown": "", "trail": "", "skin": "Skin color"}
# Each starter set's own crown and blessing / flame (its colour is its head's own: Characters.natural_card).
const STARTERS := {"angel": ["AngelNovice", "AngelSentinel", "AngelPilgrim", "AngelHerald"],
		"demon": ["DemonScamp", "DemonBrawler", "DemonCultist", "DemonTrickster"]}
const STARTER_KITS := {
	"AngelNovice": ["halo", "holy_light"], "AngelSentinel": ["halo_double", "blessed_water"],
	"AngelPilgrim": ["halo_thorn", "feather"], "AngelHerald": ["halo_star", "choir"],
	"DemonScamp": ["horns_nubs", "fire"], "DemonBrawler": ["horns_ram", "crimson"],
	"DemonCultist": ["horns_goat", "purple"], "DemonTrickster": ["horns_twist", "green"],
}
const CODE_TAG := "HHV1"
const LootTable = preload("res://scripts/loot_table.gd")
const LookBackups = preload("res://scripts/look_backups.gd")
const STARTERS_KEPT := 2   # starter sets per team (Ted)
const CHOICE_KINDS := ["head", "upper", "lower", "crown", "trail"]   # what a special voucher can be spent on: one piece, never a whole body

static var force_all = null          # tests and the preview tool: true / false instead of asking the run
static var _catalogue := {}          # role -> [item, ...]  (item: {id, role, kind, value, label})
static var _ids := {}                # id -> item


# ---------------- what there is ----------------

static func all_unlocked() -> bool:
	if force_all != null:
		return bool(force_all)
	if DisplayServer.get_name() == "headless":
		return true
	var a := OS.get_cmdline_args()
	return ("-s" in a or "--script" in a) and not OS.has_feature("template")


static func catalogue(role: String) -> Array:
	if _catalogue.has(role):
		return _catalogue[role]
	var out := []
	for o in Characters.options("head", role):
		var v := str(o[0])
		if SaraSet.accepts("head", v, role) or not Characters.is_tall(v):
			continue
		var own_body := not Characters.TALL_FIGURE.has(v)
		out.append(_item(role, "body" if own_body else "head", v, str(o[1])))
	for slot in ["upper", "lower"]:
		for o in Characters.options(slot, role):
			var v := str(o[0])
			if SaraSet.accepts(slot, v, role) or not Characters.is_tall(v) or not Characters.TALL_FIGURE.has(v):
				continue   # (a body of its own comes whole, with its head)
			out.append(_item(role, slot, Characters.body_piece(v), str(o[1])))
	for slot in ["crown", "trail", "skin"]:
		for o in Characters.options(slot, role):
			var v := str(o[0])
			if SaraSet.accepts(slot, v, role) or v in ["none", "natural"]:
				continue
			out.append(_item(role, slot, v, str(o[1])))
	_catalogue[role] = out
	for it in out:
		_ids[it["id"]] = it
	return out


static func every_item() -> Array:
	return catalogue("angel") + catalogue("demon")


static func item(id: String) -> Dictionary:
	every_item()
	return _ids.get(id, {})


static func _item(role: String, kind: String, value: String, label: String) -> Dictionary:
	return {"id": "%s:%s:%s" % [role, kind, value], "role": role, "kind": kind, "value": value, "label": label}


# The item a worn value is ("" for something free, or not an item: clean_outfit already said it may be worn).
static func item_for(role: String, slot: String, value) -> String:
	var v := str(value)
	var id := ""
	match slot:
		"head", "upper", "lower":
			var n := v.get_slice(":", 0)
			if not Characters.is_tall(n):
				return ""
			if not Characters.TALL_FIGURE.has(n):
				id = "%s:body:%s" % [role, Characters.body_kind(n)]
			else:
				id = "%s:%s:%s" % [role, slot, n if slot == "head" else Characters.body_piece(n)]
		"skin":
			id = "%s:skin:%s" % [role, Characters.skin_card(v)]
		"crown", "trail":
			id = "%s:%s:%s" % [role, slot, v]
	return id if item(id) != {} else ""


# ---------------- what you own ----------------

static func owns(role: String, slot: String, value) -> bool:
	if all_unlocked() or SaraSet.accepts(slot, value, role):
		return true
	var id := item_for(role, slot, value)
	if id == "":
		return true
	ensure_started()
	return _owned(id)


# Skins that left a body of their own for a shared figure (DJ Sqrltail_ went onto the men's body, Dec 13; twelve demons
# made mixable on it, Dec 17): an unlock or tester code from before, "<role>:body:<name>", still covers that skin's head,
# upper and lower.
const MOVED_TO_FIGURE := ["SquirrelAngel", "ZombieDemon", "MummyDemon", "FrostDemon", "VenomDemon", "FoxfireSwindler",
		"PrismaticFiend", "LanternGhost", "ImpBandleader", "ElementalFire", "ElementalWater", "ElementalEarth", "ElementalAir"]


static func _owned(id: String) -> bool:
	var d := Progress.data()
	return bool(d.get("all_items", false)) or id in d["owned"] or _moved_body_owned(id)


static func _moved_body_owned(id: String) -> bool:
	var p := id.split(":")
	if p.size() != 3 or not (p[1] in ["head", "upper", "lower"]) or not (p[2] in MOVED_TO_FIGURE):
		return false
	return ("%s:body:%s" % [p[0], p[2]]) in Progress.data()["owned"]


static func owns_id(id: String) -> bool:
	if all_unlocked():
		return true
	ensure_started()
	return _owned(id)


# How many things you own past what you started with (what makes levels slower).
static func owned_extra() -> int:
	ensure_started()
	var d := Progress.data()
	return maxi(0, d["owned"].size() - int(d["start"]))


# Older progress (one random starter a team, v0.13.0-v0.13.8) already has its "home"; a fresh one gets it when the
# player picks (choose_starters). Nothing random is given any more.
static func ensure_started() -> void:
	var d := Progress.data()
	for role in ["angel", "demon"]:
		if not d["home"].has(role):
			var have := owned_starters(role)
			if not have.is_empty():
				d["home"][role] = have[0]
	if not d["code_items"].is_empty() and not is_same(_pending_seen, d["code_items"]):
		_pending_seen = d["code_items"]
		_grant_pending(d)


static var _pending_seen = null   # (the code_items list last looked through: an update that adds items brings a new run)


# The starter sets you own whole (head, upper and lower), in STARTERS order.
static func owned_starters(role: String) -> Array:
	var out := []
	for s in STARTERS.get(role, []):
		if _owned("%s:head:%s" % [role, s]) and _owned("%s:upper:%s" % [role, s]) and _owned("%s:lower:%s" % [role, s]):
			out.append(s)
	return out


# Does a team still need its starter sets dealt (fewer than two)? Never for headless runs and tools.
static func needs_starters() -> bool:
	if all_unlocked():
		return false
	return ["angel", "demon"].any(func(r): return owned_starters(r).size() < STARTERS_KEPT)


# Deals every team that has fewer than two starter sets the random ones it lacks (Ted, Dec 17), keeping what it owns.
# Returns the sets dealt this time, by team. `rng` is for tests; the game rolls its own.
static func deal_starters(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var dealt := {}
	for role in ["angel", "demon"]:
		var have := owned_starters(role)
		var left: Array = STARTERS[role].filter(func(s): return not s in have)
		var picks := []
		while have.size() + picks.size() < STARTERS_KEPT and not left.is_empty():
			picks.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
		if not picks.is_empty():
			choose_starters(role, picks)
		dealt[role] = picks
	return dealt


# Gives a team the sets named (any already owned are fine to include). True when that leaves the team with two or more.
# The first one given becomes home if there was none.
static func choose_starters(role: String, picks: Array) -> bool:
	var ok: Array = picks.filter(func(s): return str(s) in STARTERS.get(role, []))
	var all := owned_starters(role)
	for s in ok:
		if not s in all:
			all.append(s)
	if all.size() < STARTERS_KEPT:
		return false
	for s in ok:
		grant(starter_items(role, str(s)), false)
	var d := Progress.data()
	if not d["home"].has(role):
		d["home"][role] = str(ok[0]) if not ok.is_empty() else str(all[0])
	d["start"] = d["owned"].size()
	Progress.save()
	return true

# A starter set's items: its head, upper and lower, its crown, its blessing or flame, its colour.
static func starter_items(role: String, s: String) -> Array:
	var ids := ["%s:head:%s" % [role, s], "%s:upper:%s" % [role, s], "%s:lower:%s" % [role, s],
			"%s:crown:%s" % [role, STARTER_KITS[s][0]], "%s:trail:%s" % [role, STARTER_KITS[s][1]]]
	var c := Characters.natural_card(s, role)
	if c != "":
		ids.append("%s:skin:%s" % [role, c])
	return ids.filter(func(i): return item(i) != {})


# The look you fall back to: your starter set, whole.
static func home_outfit(role: String) -> Dictionary:
	ensure_started()
	var s := str(Progress.data()["home"].get(role, STARTERS[role][0]))
	var o := Characters.classic_outfit(role)
	for slot in Characters.BODY_SLOTS:
		o[slot] = s
	o["crown"] = STARTER_KITS[s][0]
	o["trail"] = STARTER_KITS[s][1]
	o["skin"] = "natural"
	return o


static func grant(ids: Array, save := true) -> Array:
	var d := Progress.data()
	var added := []
	for id in ids:
		if item(str(id)) != {} and not str(id) in d["owned"]:
			d["owned"].append(str(id))
			d["copies"][str(id)] = maxi(1, int(d["copies"].get(str(id), 0)))
			added.append(str(id))
	if save:
		Progress.save()
	return added


# ---------------- what you may wear ----------------

# Your outfit with anything you don't own swapped for what you do (Characters.own_outfit calls this, so settings,
# saved looks, the Wardrobe and what goes online all pass through it): a head you don't own puts your starter set's
# body on; an upper or lower you don't own becomes one you own for that body (or the starter's whole body if none);
# a crown, blessing or colour you don't own becomes `keep`'s (when you own that) or the starter's. Never fails.
static func owned_outfit(o: Dictionary, role: String, keep := {}) -> Dictionary:
	if all_unlocked():
		return o
	var home := home_outfit(role)
	var out := o.duplicate()
	if not owns(role, "head", out.get("head", "")):
		for s in Characters.BODY_SLOTS:
			out[s] = home[s]
	else:
		for s in ["upper", "lower"]:
			if owns(role, s, out.get(s, "")):
				continue
			# (one that goes with the other piece too, when that's owned: a skull on a man's body stays on one)
			var other := "lower" if s == "upper" else "upper"
			var alt := _owned_piece(role, s, out, owns(role, other, out.get(other, "")))
			if alt == "":
				for s2 in Characters.BODY_SLOTS:
					out[s2] = home[s2]
				break
			out[s] = alt
	for s in ["crown", "trail", "skin"]:
		var v = out.get(s, "")
		if owns(role, s, v) or (s == "trail" and str(v) == Characters.locked_trail(out, role)):
			continue   # (a blessing an outfit is never without comes with the piece that locks it: the Warden's orb)
		var before := str(Characters.OLD_TRAILS.get(str(out["head"]), "")) if s == "trail" and str(v) == Characters.own_trail(str(out["head"]), role) else ""
		if before != "" and owns(role, "trail", before):
			out[s] = before   # (the set's new flame isn't yours yet: the one it had before, which still completes it)
			continue
		out[s] = keep[s] if keep.has(s) and owns(role, s, keep[s]) else home[s]
	return out


# An upper or lower of yours that goes with this outfit's head (and its other piece, if `both`): the head's own kind first (a piece cut
# for its body, as it always was), then whatever of yours can be on one body with it: a starter set's, which goes with everybody's since
# Jan 1. "" if none.
static func _owned_piece(role: String, slot: String, o: Dictionary, both: bool) -> String:
	var body := Characters.worn_body(o) if both else Characters.body_kind(str(o["head"]))
	var any := ""
	for e in Characters.options(slot, role):
		var v := str(e[0])
		var w := o.duplicate()
		w[slot] = v
		if not both:
			w["lower" if slot == "upper" else "upper"] = v
		if not owns(role, slot, v) or Characters.body_of(w) == "":
			continue
		if Characters.body_kind(v) in [body, Characters.ANY_BODY]:
			return v
		if any == "":
			any = v
	return any


# What picking `value` puts on over `worn`: Characters.with_body, but if that brings pieces you don't have yet, your own stay on and what
# can't be on one body with the new piece becomes your starter set's (Ted, Dec 31: "a new player won't be able to wear any of their new
# skins until they're lucky enough for full outfits"). A piece that isn't yours, or that nothing of yours goes with: as with_body says,
# for its locked card.
static func dress(worn: Dictionary, slot: String, value: String, role: String) -> Dictionary:
	var o := Characters.with_body(worn, slot, value, role)
	if all_unlocked() or not slot in Characters.BODY_SLOTS or look_owned(o, role) or not owns(role, slot, value):
		return o
	return _around(worn, slot, value, role, o)


static func _around(worn: Dictionary, slot: String, value: String, role: String, other: Dictionary) -> Dictionary:
	var home := home_outfit(role)
	var rest := Characters.BODY_SLOTS.filter(func(s): return s != slot)
	for pick in [[worn, worn], [worn, home], [home, worn], [home, home]]:
		var w := worn.duplicate()
		w[slot] = value
		for i in 2:
			w[rest[i]] = pick[i].get(rest[i], "")
		if Characters.body_of(w) != "" and rest.all(func(s): return owns(role, s, w[s])):
			return Characters.with_body(w, slot, value, role)
	return other


# May the whole body of this look be worn (the shrine and the matching sets only offer those)?
static func look_owned(o: Dictionary, role: String) -> bool:
	for s in Characters.BODY_SLOTS:
		if not owns(role, s, o.get(s, "")):
			return false
	return true


# What a matching set (one of Characters.matching_sets) puts on over what you wear: the one place that says so, for the
# Wardrobe's Sets tab and the shrine alike. A set with a blessing or flame of its own brings it (Characters.own_trail: its
# aura and team bonus need it); one without keeps yours. Of a set you own, a crown, flame or color you don't own is swapped
# as always (owned_outfit); a set whose body isn't yours comes back whole, for its locked card.
static func set_look(set_outfit: Dictionary, role: String, worn: Dictionary) -> Dictionary:
	var o := clean_set(set_outfit, role)
	if Characters.own_trail(str(o["head"]), role) == "":
		o["trail"] = worn.get("trail", o["trail"])
	return owned_outfit(o, role, worn) if look_owned(o, role) else o


# Characters.clean_outfit of a matching set, without looking each of its pieces up in the Wardrobe's lists: it was made from them. (12 ms a
# time, twice a card: over a second of the Sets tab, which the Wardrobe opens on since Dec 28. test_menu_wardrobe.gd compares the two.)
static func clean_set(set_outfit: Dictionary, role: String) -> Dictionary:
	var o := set_outfit.duplicate()
	o["skin"] = Characters.skin_card(str(o["skin"]))
	return Characters._lock_trail(Characters._fit_body(o, "head", role), role)


# What one of your saved looks puts on, everywhere it is shown or worn: as it was saved, with what you don't own swapped.
# A whole set saved while it still had another flame (Characters.OLD_TRAILS) burns with the set's own one now, if that is
# yours (Dec 26: an old Griefer look at the shrine still had the Green flame). A look saved since then says so ("v") and
# keeps whatever flame was picked for it. The saved look itself is never changed.
static func saved_look(p: Dictionary, role: String) -> Dictionary:
	var o := Characters.own_outfit(p.get("outfit", {}), role)
	if int(p.get("v", 1)) >= LookBackups.V:
		return o
	var h: String = load("res://scripts/set_auras.gd").full_set(o, role)
	if h != "" and str(o["trail"]) == str(Characters.OLD_TRAILS.get(h, "")) and owns(role, "trail", Characters.own_trail(h, role)):
		o["trail"] = Characters.own_trail(h, role)
	return o


# A Wardrobe card: is what it puts on (`wear`, the outfit after picking it) locked?
static func card_locked(role: String, slot: String, value, wear: Dictionary) -> bool:
	if all_unlocked():
		return false
	if slot in Characters.BODY_SLOTS:
		return not look_owned(wear, role)
	return not owns(role, slot, value)


static func how_to_get(role: String, slot: String, value) -> String:
	var id := item_for(role, slot, value)
	var whole := id.contains(":body:")
	return ("Locked. %sPlay online rounds and finish quests to earn XP: every level gives a voucher, and a voucher lets you "
			+ "pick one of three things. Both are behind your name plate.") % ["It comes as a whole body (head, upper and lower together). " if whole else ""]


# ---------------- vouchers ----------------

# The current voucher's three choices (made once and kept, so closing and opening again never re-rolls them).
static func voucher_offer() -> Array:
	var d := Progress.data()
	if int(d["vouchers"]) <= 0:
		return []
	if d["offer"].is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		d["offer"] = roll_offer(rng)
		LootTable.remember(d["recent"], d["offer"])
		d["dry"] = LootTable.next_dry(int(d["dry"]), d["offer"])
		Progress.save()
	return d["offer"].map(func(i): return item(str(i))).filter(func(i): return i != {})


# Three different things by rarity (loot_table.gd), kept clear of your recent ones. Things you own can come up again.
static func roll_offer(rng: RandomNumberGenerator, n := 3) -> Array:
	var d := Progress.data()
	var owned := {}
	for id in d["owned"]:
		owned[str(id)] = true
	if bool(d.get("all_items", false)):
		for it in every_item():
			owned[it["id"]] = true
	var ids := every_item().map(func(i): return i["id"])
	return LootTable.roll(ids, owned, d["recent"], int(d["dry"]), rng, n)


# How many of a thing you have (0 for none; duplicates kept from vouchers count up).
static func copies(id: String) -> int:
	if not _owned(id):
		return 0
	return maxi(1, int(Progress.data()["copies"].get(id, 1)))


# How many different things you own, of how many there are, and how many copies you have beyond the first of each.
# "code": an everything-code unlocked the first of each. A copy beyond the first always came from a voucher (pick).
static func tally() -> Dictionary:
	var t := {"kinds": 0, "all": 0, "spare": 0, "code": bool(Progress.data().get("all_items", false))}
	for it in every_item():
		var n := copies(str(it["id"]))
		t["all"] += 1
		t["kinds"] += mini(n, 1)
		t["spare"] += maxi(n - 1, 0)
	return t


static func pick(id: String) -> bool:
	var d := Progress.data()
	if int(d["vouchers"]) <= 0 or not id in d["offer"]:
		return false
	if _owned(id):   # (_owned, not only the list: what came out after an everything-code was used isn't in it, and lost this copy)
		d["copies"][id] = copies(id) + 1
		if not id in d["owned"]:
			d["owned"].append(id)
	else:
		grant([id], false)
	LootTable.remember(d["recent"], [id])
	d["vouchers"] = int(d["vouchers"]) - 1
	d["offer"] = []
	Progress.save()
	return true


# What a special voucher offers a team: every single piece of the catalogue (what the other vouchers deal from) that you
# don't own yet, of any rarity. Whole bodies are three pieces in one and a color isn't a piece, so neither is in it.
static func choice_items(role: String) -> Array:
	ensure_started()
	return catalogue(role).filter(_can_choose)


static func _can_choose(it: Dictionary) -> bool:
	return it.get("kind", "") in CHOICE_KINDS and not _owned(str(it["id"]))


# Spends a special voucher on a piece: the piece in and the voucher out in the same save, so a crash leaves either both or
# neither. False, and nothing changed, when there is no voucher or the piece isn't one it can be spent on.
static func pick_choice(id: String) -> bool:
	ensure_started()
	var why := Progress.next_choice()
	if why == "" or not _can_choose(item(id)):
		return false
	var d := Progress.data()
	grant([id], false)
	LootTable.remember(d["recent"], [id])
	d["choices"][why] = id
	Progress.save()
	return true


# "" when a piece could be put on today if it were yours; otherwise the body it is cut for, which the Wardrobe can't put you
# in yet: that takes a whole outfit of yours on it (card_locked). Said before a special voucher goes on such a piece.
static func waits_for_body(it: Dictionary) -> String:
	var role: String = it["role"]
	var slot: String = it["kind"]
	if not slot in Characters.BODY_SLOTS:
		return ""
	var kind := Characters.body_kind(str(it["value"]))
	var home := home_outfit(role)
	var fits := func(body: String) -> bool: return Characters.head_fits(kind, body) if slot == "head" else Characters.piece_fits(kind, body)
	if fits.call(Characters.worn_body(home)):
		return ""
	for o in Characters.options("head", role):
		var h := str(o[0])
		if not owns(role, "head", h) or not (Characters.body_kind(h) == "skeleton" or fits.call(Characters.body_kind(h))):
			continue   # (looked at first: dressing up in every one of them took a sixth of a second)
		var wear := Characters.with_body(home, "head", h, role)
		if look_owned(wear, role) and fits.call(Characters.worn_body(wear)):
			return ""
	for o in Characters.options(slot, role):   # (or it is the last piece you lack of its own outfit)
		if item_for(role, slot, o[0]) == it["id"]:
			var whole := Characters.with_body(home, slot, str(o[0]), role)
			if Characters.BODY_SLOTS.all(func(s): return s == slot or owns(role, s, whole[s])):
				return ""
	return kind


# What the host sent, applied (the only way XP comes in): see Progress.apply_award.
static func take_award(a) -> Dictionary:
	return Progress.apply_award(a, owned_extra())


# A finished quest's claim button (quest_panel.gd): its XP, once. See Progress.claim.
static func claim_quest(key: String) -> int:
	return Progress.claim(key, owned_extra())


# ---------------- tester codes ----------------

static func payload(label: String, items: String, date: String) -> String:
	return "%s|%s|%s|%s" % [CODE_TAG, label.replace("|", "/").strip_edges(), items.replace(" ", ""), date]


static func make_code(text: String, key: CryptoKey) -> String:
	var sig := Crypto.new().sign(HashingContext.HASH_SHA256, text.sha256_buffer(), key)
	return _b64url(text.to_utf8_buffer()) + "." + _b64url(sig)


static func public_key() -> CryptoKey:
	var k := CryptoKey.new()
	return k if k.load_from_string(UpdateKey.PEM, true) == OK else null


# A code's contents if its signature checks out ({} if not): {"label", "items" (ids), "date", "payload"}.
static func read_code(code: String, key: CryptoKey = null) -> Dictionary:
	var c := code.strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	var parts := c.split(".")
	if parts.size() != 2:
		return {}
	var body := _unb64url(parts[0])
	var sig := _unb64url(parts[1])
	if body.is_empty() or sig.is_empty():
		return {}
	var text := body.get_string_from_utf8()
	var f := text.split("|")
	if f.size() != 4 or f[0] != CODE_TAG:
		return {}
	if key == null:
		key = public_key()
	if key == null or not Crypto.new().verify(HashingContext.HASH_SHA256, text.sha256_buffer(), sig, key):
		return {}
	var ids := []
	var later := []
	var every := false
	for i in f[2].split(",", false):
		if i in ["all", "all-but-owner"]:   # (the same: the owner-only set is never an item)
			ids = every_item().map(func(e): return e["id"])
			every = true
			later = []
			break
		var now := resolve_id(i)
		if now.is_empty():
			later.append(i)
		for n in now:
			if not n in ids:
				ids.append(n)
	return {"label": f[1], "items": ids, "later": later, "all": every, "date": f[3], "payload": text}


# An id a code names, as this version's items (Dec 16: codes made Dec 13 lost things without a word):
#   - itself, when it is one;
#   - a skin colour folded into a plain card since (Characters.SKIN_TWINS: "demon:skin:own:PanTrickster" is
#     "demon:skin:hellred" now), and any head, upper or lower whose character has moved between a body of its own and
#     a shared figure: what wearing it needs today (item_for);
#   - a "body" whose character moved to a shared figure (MOVED_TO_FIGURE: DJ Sqrltail_): its head, upper and lower;
#   - [] for something this version doesn't have yet (a code pasted before the update that adds it): redeem_code keeps
#     it, and ensure_started grants it once an update brings it.
static func resolve_id(id: String) -> Array:
	if item(id) != {}:
		return [id]
	var p := id.split(":")
	if p.size() < 3 or not p[0] in ["angel", "demon"]:
		return []
	var role := p[0]
	var value := ":".join(p.slice(2))
	var out := []
	match p[1]:
		"body":
			for s in Characters.BODY_SLOTS:
				out.append(item_for(role, s, value))
		"head", "upper", "lower", "skin", "crown", "trail":
			out.append(item_for(role, p[1], value))
	out = out.filter(func(i): return i != "")
	var uniq := []
	for i in out:
		if not i in uniq:
			uniq.append(i)
	return uniq


# The whole of one character's set, as a code gives it (tools/make_grant_code.gd --sets=): its head, upper and lower
# (or its body), its set crown, its own blessing or flame, and its colour's card. Everything SetAuras.full_set reads.
static func set_items(role: String, c: String) -> Array:
	var ids := []
	for s in Characters.BODY_SLOTS:
		ids.append(item_for(role, s, c))
	ids.append(item_for(role, "crown", Characters.set_crown(c)))
	ids.append(item_for(role, "trail", Characters.own_trail(c, role)))
	var card := Characters.natural_card(c, role)
	if card != "":
		ids.append(item_for(role, "skin", card))
	var out := []
	for i in ids:
		if i != "" and not i in out:
			out.append(i)
	return out


# Redeems a code: [ok, what to tell the player]. Pasting one again picks up anything it names that you still lack (an
# item an update has added since, or one an older version of the game dropped); only a code with nothing left to give
# says it was used.
static func redeem_code(code: String, key: CryptoKey = null) -> Array:
	var r := read_code(code, key)
	if r.is_empty():
		return [false, "That code isn't valid (check it was pasted whole)."]
	var d := Progress.data()
	var h := str(r["payload"]).sha256_text()
	ensure_started()
	var used: bool = h in d["codes"]
	if used and r["all"]:
		if bool(d.get("all_items", false)):
			return [false, "That code has already been used here."]
		d["all_items"] = true   # (an "all" code used before v0.13.1: it covers what came since too)
		Progress.save()
		return [true, "Code accepted: everything is unlocked, now and in later updates."]
	if not used:
		d["codes"].append(h)
	if r["all"]:
		d["all_items"] = true   # (an "all" code owns everything added later as well, not just what exists today)
	for i in r["later"]:
		if not i in d["code_items"]:
			d["code_items"].append(i)
	var added := grant(r["items"], false)
	if used and added.is_empty():
		Progress.save()
		return [false, "That code has already been used here."]
	Progress.save()
	var msg := "Code accepted: %d new thing%s unlocked." % [added.size(), "" if added.size() == 1 else "s"]
	if not r["later"].is_empty():
		msg += " %d more come%s with a later update." % [r["later"].size(), "s" if r["later"].size() == 1 else ""]
	return [true, msg]


# Code items an older version didn't have, granted now that this one does (ensure_started).
static func _grant_pending(d: Dictionary) -> void:
	var left := []
	var now := []
	for i in d["code_items"]:
		var r := resolve_id(str(i))
		if r.is_empty():
			left.append(i)
		now.append_array(r)
	if now.is_empty():
		return
	grant(now, false)
	d["code_items"].clear()
	d["code_items"].append_array(left)
	Progress.save()


static func _b64url(b: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(b).replace("+", "-").replace("/", "_").replace("=", "")


static func _unb64url(s: String) -> PackedByteArray:
	var t := s.replace("-", "+").replace("_", "/")
	while t.length() % 4 != 0:
		t += "="
	return Marshalls.base64_to_raw(t)
