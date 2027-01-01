# Steam Inventory item definitions for every voucher item, ready for the day the game is on Steam (Ted, Dec 16: "This is
# never for profit, so please set it up for however we have to trade"):
#   godot --headless -s res://tools/make_steam_itemdefs.gd [-- --appid=<the Steam app id>]
# writes steam/itemdefs.json (upload it in Steamworks > Inventory > Item Definitions) and keeps steam/item_ids.json.
#
# What it sets up:
#   - every item is TRADABLE and NOT MARKETABLE: players can swap and gift, nothing sells for money on the Community
#     Market (which would put a cash value on things in a never-for-profit game);
#   - the starter sets' pieces have a second, non-tradable definition ("Golden (Angel Halo, Starter)") used only for what the first-start
#     picker gives, so free accounts can't be farmed for tradable starters (the copies that come from vouchers trade);
#   - one plain generator per rarity tier (equal odds, a full-set card a third: LootTable.share) and a "voucher slot" generator over the
#     tiers by LootTable.TIER_WEIGHTS, for anything that ever wants Steam to do a plain roll;
#   - each name says what the thing is, "Golden (Angel Halo)": a trade or a Steam message shows nothing else about it;
#   - tags team / kind / tier / game_id on each, and the tier colour as its name colour.
# Item ids are FOREVER: steam/item_ids.json maps each game id to its Steam itemdefid, a new item gets the next free number
# and nothing is ever renumbered or reused (a removed item keeps its number, marked hidden). Commit both files.
#
# Not decided yet (see CLAUDE.md, "Loot and Steam"): how a kept voucher choice becomes a Steam grant that can't be faked.
# The game's own voucher rules (no repeats, memory, pity, new-item nudge) can't be expressed in Steam generators, so the
# game keeps rolling the three choices and only the grant goes through Steam. Icons need hosted pictures (icon_url):
# left empty here.
extends SceneTree

const Unlocks = preload("res://scripts/unlocks.gd")
const LT = preload("res://scripts/loot_table.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")

const OUT := "res://steam/itemdefs.json"
const IDS := "res://steam/item_ids.json"
const FIRST_ITEM := 1000        # items from here up
const TIER_GEN := 100           # 100..104: one generator per tier
const SLOT_GEN := 110           # a voucher slot: a tier by weight, then an item


func _initialize() -> void:
	var appid := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--appid="):
			appid = int(a.substr(8))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://steam"))
	var ids := {}
	if FileAccess.file_exists(IDS):
		var got = JSON.parse_string(FileAccess.get_file_as_string(IDS))
		if typeof(got) == TYPE_DICTIONARY:
			ids = got
	var next := FIRST_ITEM
	for v in ids.values():
		next = maxi(next, int(v) + 1)
	var starters := {}
	for role in ["angel", "demon"]:
		for s in Unlocks.STARTERS[role]:
			for id in Unlocks.starter_items(role, s):
				starters[id] = true
	var items := []
	var by_tier := [[], [], [], [], []]
	var live := {}
	for it in Unlocks.every_item():
		var gid: String = it["id"]
		live[gid] = true
		for key in [gid] + ([gid + "#starter"] if starters.has(gid) else []):
			if not ids.has(key):
				ids[key] = next
				next += 1
			var t := LT.tier_of(gid)
			var starter: bool = key.ends_with("#starter")
			items.append({
				"itemdefid": int(ids[key]), "type": "item",
				"name": "%s (%s %s%s)" % [it["label"], str(it["role"]).capitalize(), VoucherPanel.kind_name(it).capitalize(), ", Starter" if starter else ""],
				"description": VoucherPanel.kind_text(it) + (". Part of a starter set: can't be traded." if starter else ""),
				"display_type": "%s %s" % [LT.TIER_NAMES[t], VoucherPanel.kind_text(it).get_slice("·", 1).strip_edges()],
				"name_color": LT.TIER_COLORS[t].to_html(false), "background_color": "1b1734",
				"tradable": not starter, "marketable": false,
				"tags": "team:%s;kind:%s;tier:%s;game_id:%s" % [it["role"], it["kind"], LT.TIER_NAMES[t].to_lower(), gid.replace(":", "/")],
				"icon_url": "", "icon_url_large": "",
			})
			if not starter:
				by_tier[t].append("%dx%d" % [int(ids[key]), roundi(LT.share(gid) * 3.0)])
	for key in ids:   # a game id that's gone keeps its number, hidden from players
		if not live.has(str(key).trim_suffix("#starter")):
			items.append({"itemdefid": int(ids[key]), "type": "item", "name": str(key), "hidden": true, "tradable": false, "marketable": false})
	for t in by_tier.size():
		items.append({"itemdefid": TIER_GEN + t, "type": "generator", "name": "%s item" % LT.TIER_NAMES[t],
				"bundle": ";".join(by_tier[t]), "hidden": true})
	items.append({"itemdefid": SLOT_GEN, "type": "generator", "name": "Voucher slot", "hidden": true,
			"bundle": ";".join(range(by_tier.size()).map(func(t): return "%dx%d" % [TIER_GEN + t, roundi(LT.TIER_WEIGHTS[t] * 10)]))})
	items.sort_custom(func(a, b): return int(a["itemdefid"]) < int(b["itemdefid"]))
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"appid": appid, "items": items}, "\t") + "\n")
	f = FileAccess.open(IDS, FileAccess.WRITE)
	var keys := ids.keys()
	keys.sort()
	var ordered := {}
	for k in keys:
		ordered[k] = ids[k]
	f.store_string(JSON.stringify(ordered, "\t") + "\n")
	print("steam/itemdefs.json: %d definitions (%d items, %d starter copies), appid %d%s" % [items.size(), live.size(),
			starters.size(), appid, "  (pass --appid= once the game has one)" if appid == 0 else ""])
	quit()
