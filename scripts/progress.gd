# Earned looks (Ted, Dec 13, v0.13.0): XP from online rounds fills levels, each level gives a voucher, a voucher shows
# three things you don't own and you keep one. This file is the numbers, the XP maths, the quests and the saved
# progress; unlocks.gd says what there is to own; voucher_panel.gd is what the player sees.
#
# Who counts (Ted: "I'm not really keen on people being able to just edit their own sets of skins"):
#   - The HOST counts everyone's XP (net_game.gd, the lines marked "(unlocks)") and sends each player only their own
#     award after the round, by a reliable rpc to that player alone. A player's own game never adds XP by itself: the
#     only way in is apply_award(), called with what the host sent (or, on the host, what it worked out for itself).
#   - XP only counts in an online round with at least MIN_PLAYERS real players (no bots exist online; no solo round,
#     no practice, no test round from Creative).
#   - Quests are tracked from the events in those awards only, so they follow the host's count too. A finished quest
#     waits to be claimed (Ted, Dec 14: "the player can just click a verification button"): quest_panel.gd on the main
#     menu and in the lobby; claim() pays it once. A claim adds nothing a finished quest didn't already pay before (it
#     used to be paid with the award), and a quest still only finishes from the host's own events.
#   - The progress file is sealed: AES-256 (CBC) with a key made from a random secret kept beside it, plus an HMAC over it
#     all. Inside it says whose it is, by two marks: this PC's id, and its name with the player's (hashes only). One of the
#     two has to fit. A file that fails its check (edited, copied from another PC, its secret gone) is never used.
#     safe_file.gd keeps one copy of it and of the secret, for a save cut short by a crash or a power cut; that copy has to
#     pass the same check, and with none that does it is a fresh start.
#   - Until v0.22.0 the PC's id was part of the key itself. A big Windows upgrade can give a PC a new id (Dec 29), and then
#     everything earned was locked away for good, and written over. So: two marks now, put right at the next start when one
#     has changed; a file of its own (progress2.dat: an older game leaves it alone); the old file is read once and never
#     touched again. Somebody who deletes the new file gets the old one's progress back, nothing newer.
#   - A save that can't be opened is never written over: it goes into user://kept_progress first, with its key, and the
#     player is told (trouble). If it can't be copied there, nothing is saved in this run.
#   - The copy is no way to undo a spent voucher: SETTLE seconds after a save, and as the game closes or starts, it is
#     made the same as the file (same_copy), so damaging the file brings back what was in it. Somebody who puts back an
#     old copy of the files they made themselves still can, as always.
#   - A special voucher (give_choice) is the one thing a player's own game gives by itself: once for each reason, ever.
# Being honest: with no server of our own, a modified game can still cheat (a hacked host can award itself anything,
# and anyone who reads this code can rebuild the key on their own PC). This keeps out casual editing of a save file,
# not a determined cheat. A cheat only changes what that cheater wears.
extends RefCounted

# ---------------- the numbers (all first guesses: Ted, "every number is a first guess") ----------------
const MIN_PLAYERS := 3              # real players in the round for any XP
const ROUND_XP := 100               # a full round, present all of it
const FULL_ROUND_SECONDS := 150.0   # a round this long or longer pays the whole ROUND_XP (a 40 s round pays less)
const MIN_SHARE := 0.1              # present for less than this share of the round: nothing
const WIN_XP := 50                  # on the winning side at the end (pro-rated like the round, and by its length)
const CATCH_XP := 25                # each demon you redeemed
const CATCH_CAP := 6                # catches paid per round at most
const AWARD_MAX := 1000             # an award bigger than this is cut down (a bad host)
const DAILY_QUEST_XP := 120
const WEEKLY_QUEST_XP := 500
const DAILY_QUESTS := 3
const WEEKLY_QUESTS := 3
const LATE_MAX := 30                # finished quests from earlier days or weeks still waiting to be claimed, at most
# What a level costs: the same every time (Ted, Dec 16: with duplicates allowed, "owning more makes levels slower" no
# longer meant anything). About 130 XP a round on average: a voucher every ~4 rounds, more with the day's quests.
# (Until v0.13.8 it was 350, then 150 more for each thing owned, up to 3,600.) A first guess.
const LEVEL_XP := 500

# Quests: [id, text (%d = how many), event counted, daily count, weekly count]. Picked from the date (UTC), so everyone
# has the same ones today and this week.
const QUESTS := [
	["rounds", "Play %d online rounds", "round", 3, 15],
	["angel_rounds", "Play %d rounds as an angel", "angel", 2, 8],
	["demon_rounds", "Play %d rounds as a demon", "demon", 2, 8],
	["catches", "Exorcise %d demons", "catches", 2, 10],
	["survive", "Survive %d rounds as a demon", "survived", 1, 5],
	["wins", "Win %d rounds", "won", 2, 10],
]

const FILE := "user://progress2.dat"
const OLD_FILE := "user://progress.dat"      # (v0.13.0 to v0.22.0)
const KEPT_DIR := "user://kept_progress"     # saves that couldn't be opened, each with its key
const SECRET_FILE := "user://progress.key"
const SafeFile = preload("res://scripts/safe_file.gd")
const SETTLE := SafeFile.SETTLED + 2.0   # seconds from a save until the kept copy holds it too
const MAGIC := "HHP2"
const OLD_MAGIC := "HHP1"   # sealed with the PC's id in the key

static var _data := {}
static var _loaded := false
static var _memory := false          # headless and tool runs: nothing read or written (Ted's real progress untouched)
static var path_override := ""       # tests: seal to this file instead
static var secret_override := PackedByteArray()   # tests: this secret instead of the one on disk
static var secret_file := SECRET_FILE   # (tests: another)
static var old_override := ""        # tests: the old file, beside path_override (none: there is no old one)
static var kept_dir := KEPT_DIR      # (tests: another)
static var pc_id := ""               # tests: a PC with this id...
static var pc_name := ""             # ...and this name
static var trouble := false          # a save was there and couldn't be opened: main.gd tells the player
static var _hands_off := false       # ...and couldn't be put aside either: it stays as it is, nothing is saved
static var _saves := 0               # (counts them: _same_copy_later)
static var _copy_behind := false     # the kept copy is from before the last save


# ---------------- XP maths (the host's side) ----------------

# Does this round pay XP at all? (`players`: real players in it when it started)
static func round_counts(players: int, test_round: bool, solo_round: bool) -> bool:
	return players >= MIN_PLAYERS and not test_round and not solo_round


# One player's award for a round. `share` the part of the round they were in (0..1), `seconds` how long it ran,
# `role` the team they started it on, `survived` a demon at the end, never caught.
static func round_award(share: float, seconds: float, won: bool, catches: int, role: String, survived: bool) -> Dictionary:
	share = clampf(share, 0.0, 1.0)
	if share < MIN_SHARE:
		return {}
	var length := clampf(seconds / FULL_ROUND_SECONDS, 0.0, 1.0)
	var why := []
	var base := roundi(ROUND_XP * share * length)
	why.append(["Round", base] if share > 0.95 else ["Round (%d%% of it)" % roundi(share * 100.0), base])
	if won:
		why.append(["Win", roundi(WIN_XP * share * length)])   # (a 20 s round pays a sliver of it too)
	var c := mini(maxi(catches, 0), CATCH_CAP)
	if c > 0:
		why.append(["%d catch%s" % [c, "" if c == 1 else "es"], c * CATCH_XP])
	var xp := 0
	for w in why:
		xp += int(w[1])
	return {"v": 1, "xp": xp, "why": why,
			"ev": {"round": 1, "angel": int(role == "angel"), "demon": int(role == "demon"), "catches": c,
					"survived": int(survived), "won": int(won)}}


# What a level costs (flat since Dec 16; the argument is kept so older callers still read the same).
static func level_cost(_owned_extra := 0) -> int:
	return LEVEL_XP


# ---------------- quests ----------------

static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


static func this_week(day := -1) -> int:
	return int(floor(((today() if day < 0 else day) + 3) / 7.0))   # (weeks from Monday: 1 Jan 1970 was a Thursday)


# The quests for a day or a week: [[id, text, event, need], ...]. The same for everyone (seeded from the date).
static func quests(weekly: bool, when := -1) -> Array:
	var n := (this_week() if weekly else today()) if when < 0 else when
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(("week" if weekly else "day") + str(n))
	var pool := range(QUESTS.size())
	var out := []
	for i in (WEEKLY_QUESTS if weekly else DAILY_QUESTS):
		var k: int = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var q: Array = QUESTS[k]
		var need: int = q[4] if weekly else q[3]
		out.append([q[0], (q[1] % need).replace(" 1 rounds", " 1 round").replace(" 1 demons", " 1 demon"), q[2], need])
	return out


# ---------------- the progress itself ----------------

static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _data


static func fresh() -> Dictionary:
	# ("all_items" was missing here until Dec 14, so unseal() dropped it: an "all" code's "later items too" was forgotten
	# at the next start, and the save after that lost it for good)
	return {"v": 1, "xp": 0, "total_xp": 0, "level": 0, "vouchers": 0, "offer": [], "owned": [], "home": {},
			"start": 0, "codes": [], "all_items": false, "qday": -1, "qd": {}, "qd_done": [], "qd_claimed": [],
			"qweek": -1, "qw": {}, "qw_done": [], "qw_claimed": [], "late": [],
			"copies": {}, "recent": [], "dry": 0,   # (loot_table.gd: copies owned, the no-repeat memory, the pity count)
			"code_items": [],   # (unlocks.gd: items a redeemed code names that this version doesn't have yet)
			"choices": {},       # (special vouchers: what each was given for -> the piece it went on, "" while it waits)
			"own_set": false}   # (this player has the owner-only set: it stays theirs when the PC's id changes)


# Start over in memory (tests; and the headless and tool runs never touch the file at all).
static func reset_memory() -> void:
	_data = fresh()
	_loaded = true
	_memory = true


static func _load() -> void:
	_loaded = true
	_memory = path_override == "" and (DisplayServer.get_name() == "headless" or _tool_run())
	_data = fresh()
	trouble = false
	_hands_off = false
	if _memory:
		return
	var p := _path()
	var from := p
	if not _there(p):
		from = _old_path()
		if from == "" or not _there(from):
			return
	var kept_key := _bytes_of(secret_file)   # (as it was: a spoiled one is made anew by _secret)
	var secret := _secret()
	var good := func(b: PackedByteArray) -> bool: return not unseal(b, secret).is_empty()
	var got := unseal(SafeFile.read(from, good), secret)
	if got.is_empty():
		push_warning("Progress: the saved progress failed its check, so it starts fresh. (The old one is kept.)")
		trouble = true
		if from == p:   # (the old file is never written to anyway)
			_hands_off = not _put_aside(p, kept_key)
		return
	_data = got
	for more in ["", ".bak"]:   # (a save cut short, the game stopped before the copy had caught up, or the PC has a new id)
		var b := _bytes_of(p + more)
		if unseal(b, secret) != got or _marks_in(b, secret) != marks():
			_copy_behind = true
			_write(0.0)
	same_copy()


# Is there a save by that name (or one that only needs its last step)?
static func _there(p: String) -> bool:
	return FileAccess.file_exists(p) or FileAccess.file_exists(p + ".new")


static func _bytes_of(p: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray()


# A save that can't be opened, its copies and the key, copied into KEPT_DIR, once each. True when nothing is left that only
# the save itself holds.
static func _put_aside(p: String, key: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(kept_dir)
	var all := true
	for more in ["", ".new", ".bak"]:
		if not FileAccess.file_exists(p + more):
			continue
		var f := FileAccess.open(p + more, FileAccess.READ)
		if f == null:   # (something holds it: there may be a whole save in there)
			all = false
			continue
		var b := f.get_buffer(f.get_length())
		f.close()
		if b.count(0) == b.size():   # (empty, or the zeros of a power cut)
			continue
		var name := kept_dir.path_join("%s_%s" % [Time.get_date_string_from_system(), _sha(b).hex_encode().left(8)])
		for part in [[name + ".dat", b], [name + ".key", key]]:
			if _bytes_of(part[0]) == part[1]:
				continue
			var to := FileAccess.open(part[0], FileAccess.WRITE)
			if to != null:
				to.store_buffer(part[1])
				to.close()
			all = all and _bytes_of(part[0]) == part[1]
	return all


# The player has the owner-only set (sara_set.gd): kept with the progress from then on.
static func keep_own_set() -> void:
	if not bool(data()["own_set"]):
		_data["own_set"] = true
		save()


static func save() -> void:
	if _write(SafeFile.SETTLED):
		_copy_behind = true
		_same_copy_later()


static func _write(settled: float) -> bool:
	if _memory or not _loaded or _hands_off:
		return false
	var secret := _secret()
	var ok := SafeFile.write(_path(), seal(_data, secret), func(b: PackedByteArray) -> bool: return not unseal(b, secret).is_empty(), settled)
	if not ok:
		push_warning("Progress: couldn't be saved (is the disk full?)")
	return ok


# The kept copy brought up to the last save: saved again, so what the file held becomes the copy. (Not in the save itself:
# a power cut right after it could then spoil both. main.gd calls this as the game closes.)
static func same_copy() -> void:
	if _copy_behind and _write(0.0):
		_copy_behind = false


static func _same_copy_later() -> void:
	_saves += 1
	var n := _saves
	var p := _path()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.create_timer(SETTLE).timeout.connect(func():
			if n == _saves and p == _path():
				same_copy())


static func _path() -> String:
	return path_override if path_override != "" else FILE


static func _old_path() -> String:
	return old_override if path_override != "" else OLD_FILE


static func _tool_run() -> bool:
	var a := OS.get_cmdline_args()
	return ("-s" in a or "--script" in a) and not OS.has_feature("template")


# This install's own random secret (made once, kept beside the progress).
static func _secret() -> PackedByteArray:
	if not secret_override.is_empty():
		return secret_override
	var good := func(b: PackedByteArray) -> bool: return b.size() == 32 and b.count(0) < 16   # (zeros: a power cut)
	var s := SafeFile.read(secret_file, good, true)
	if s.is_empty():
		s = Crypto.new().generate_random_bytes(32)
	SafeFile.write(secret_file, s, good)   # (nothing is written when it is the same)
	SafeFile.twin(secret_file, s)
	return s


static func _id() -> String:
	return pc_id if pc_id != "" else OS.get_unique_id()


# What says whose a save is: this PC's id, and its name with the player's (on Windows; elsewhere the id is one that stays).
static func marks() -> Dictionary:
	var name := pc_name
	if name == "" and OS.get_environment("COMPUTERNAME") != "":
		name = OS.get_environment("COMPUTERNAME") + "|" + OS.get_environment("USERNAME")
	return {"id": _mark("id", _id()), "name": _mark("name", name)}


static func _mark(kind: String, what: String) -> String:
	return "" if what == "" else ("halos-and-horns-progress|%s|%s" % [kind, what]).sha256_text()


# `old`: as it was until v0.22.0, with the PC's id in it.
static func _keys(secret: PackedByteArray, old := false) -> Array:
	var base := secret.duplicate()
	base.append_array((("|" + _id() + "|halos-and-horns-progress") if old else "|halos-and-horns-progress-2").to_utf8_buffer())
	var enc := base.duplicate()
	enc.append_array("enc".to_utf8_buffer())
	var mac := base.duplicate()
	mac.append_array("mac".to_utf8_buffer())
	return [_sha(enc), _sha(mac)]


static func _sha(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish()


# The progress as sealed bytes: MAGIC, a random IV, AES-256-CBC of the JSON (PKCS#7 padded), an HMAC-SHA256 of it all.
static func seal(d: Dictionary, secret: PackedByteArray) -> PackedByteArray:
	var keys := _keys(secret)
	var whole := d.duplicate()
	whole["pc"] = marks()
	var plain := JSON.stringify(whole).to_utf8_buffer()
	var pad := 16 - plain.size() % 16
	for i in pad:
		plain.append(pad)
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, keys[0], iv)
	var ct := aes.update(plain)
	aes.finish()
	var out := MAGIC.to_ascii_buffer()
	out.append_array(iv)
	out.append_array(ct)
	out.append_array(Crypto.new().hmac_digest(HashingContext.HASH_SHA256, keys[1], out))
	return out


# What is in sealed bytes, just as it was put in; {} when they aren't whole or the secret isn't theirs.
static func _open(b: PackedByteArray, secret: PackedByteArray) -> Dictionary:
	if b.size() < 4 + 16 + 16 + 32 or (b.size() - 52) % 16 != 0:
		return {}
	var magic := b.slice(0, 4).get_string_from_ascii()
	if magic != MAGIC and magic != OLD_MAGIC:
		return {}
	var keys := _keys(secret, magic == OLD_MAGIC)
	var body := b.slice(0, b.size() - 32)
	if not Crypto.new().constant_time_compare(Crypto.new().hmac_digest(HashingContext.HASH_SHA256, keys[1], body), b.slice(b.size() - 32)):
		return {}
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, keys[0], b.slice(4, 20))
	var plain := aes.update(b.slice(20, b.size() - 32))
	aes.finish()
	var pad := plain[plain.size() - 1] if plain.size() > 0 else 0
	if pad < 1 or pad > 16:
		return {}
	var parsed = JSON.parse_string(plain.slice(0, plain.size() - pad).get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY or int(parsed.get("v", 0)) != 1:
		return {}
	if magic == OLD_MAGIC:
		parsed["pc"] = {}   # (its key says whose it is)
	elif typeof(parsed.get("pc")) != TYPE_DICTIONARY:
		return {}
	return parsed


static func _marks_in(b: PackedByteArray, secret: PackedByteArray) -> Dictionary:
	return _open(b, secret).get("pc", {})


# The progress from sealed bytes, or {} when anything about it is wrong.
static func unseal(b: PackedByteArray, secret: PackedByteArray) -> Dictionary:
	var parsed := _open(b, secret)
	if parsed.is_empty():
		return {}
	if b.slice(0, 4).get_string_from_ascii() == MAGIC:
		var here := marks()
		if not ["id", "name"].any(func(m): return here[m] != "" and str(parsed["pc"].get(m, "")) == here[m]):
			return {}   # (another PC's)
	var d := fresh()
	for k in d:   # (only the keys we know, each its own type)
		if not parsed.has(k):
			continue
		var v = parsed[k]
		if typeof(d[k]) == TYPE_INT and typeof(v) in [TYPE_INT, TYPE_FLOAT]:
			d[k] = int(v)
		elif typeof(v) == typeof(d[k]):
			d[k] = v
	for p in [["qd_claimed", "qd_done"], ["qw_claimed", "qw_done"]]:
		if not parsed.has(p[0]):   # (saved before claiming, v0.13.4 and older: finished quests were already paid then)
			d[p[0]] = d[p[1]].duplicate()
	return d


# ---------------- special vouchers ----------------

# A voucher for one single piece of the player's own choice (unlocks.gd says which there are and spends it: pick_choice),
# given once for each `why`, ever: false when that one was given before, spent or not. The reason stays in the save with
# what it was spent on, so nothing has to be counted twice. Saved at once.
static func give_choice(why: String) -> bool:
	var d := data()
	if why == "" or d["choices"].has(why):
		return false
	d["choices"][why] = ""
	save()
	return true


# How many special vouchers wait to be spent.
static func choices_left() -> int:
	return data()["choices"].values().count("")


# What the next one to spend was given for ("" for none).
static func next_choice() -> String:
	var d := data()
	for why in d["choices"]:
		if typeof(d["choices"][why]) == TYPE_STRING and d["choices"][why] == "":
			return str(why)
	return ""


# ---------------- applying what the host sent ----------------

# An award from the host (net_game.s_award, or the host's own). Adds the XP, counts the quests (a finished one waits to
# be claimed), turns full levels into vouchers, saves. Returns what to show: {"xp", "lines": [[text, xp]...],
# "vouchers_new", "quests": [[text, xp]...] (just finished, to claim)}; {} for nothing.
static func apply_award(a, owned_extra: int) -> Dictionary:
	if typeof(a) != TYPE_DICTIONARY or int(a.get("v", 0)) != 1:
		return {}
	var d := data()
	var lines := []
	var xp := 0
	if typeof(a.get("why")) == TYPE_ARRAY:
		for w in a["why"]:
			if typeof(w) == TYPE_ARRAY and w.size() == 2:
				lines.append([str(w[0]).substr(0, 40), clampi(int(w[1]), 0, AWARD_MAX)])
	xp = clampi(int(a.get("xp", 0)), 0, AWARD_MAX)
	var ev = a.get("ev", {})
	var finished := []
	if typeof(ev) == TYPE_DICTIONARY:
		finished = _count_quests(ev)
	var before := int(d["vouchers"])
	add_xp(xp, owned_extra)
	save()
	return {"xp": xp, "lines": lines, "vouchers_new": int(d["vouchers"]) - before, "quests": finished}


# XP in, levels out (each a voucher). Only apply_award calls this in the game.
static func add_xp(xp: int, owned_extra: int) -> void:
	var d := data()
	d["xp"] = int(d["xp"]) + maxi(xp, 0)
	d["total_xp"] = int(d["total_xp"]) + maxi(xp, 0)
	while int(d["xp"]) >= level_cost(owned_extra + int(d["vouchers"])):
		d["xp"] = int(d["xp"]) - level_cost(owned_extra + int(d["vouchers"]))
		d["level"] = int(d["level"]) + 1
		d["vouchers"] = int(d["vouchers"]) + 1


# A new day or week: its quests start over. One finished but never claimed is kept in "late", to claim later (never lost
# to the clock). True if anything changed.
static func _roll() -> bool:
	var d := data()
	var changed := false
	for r in [[false, "qday", "qd", "qd_done", "qd_claimed", today(), DAILY_QUEST_XP, "d"],
			[true, "qweek", "qw", "qw_done", "qw_claimed", this_week(), WEEKLY_QUEST_XP, "w"]]:
		var was := int(d[r[1]])
		if was == int(r[5]):
			continue
		if was >= 0:
			for q in quests(r[0], was):
				if q[0] in d[r[3]] and not q[0] in d[r[4]]:
					d["late"].append([q[1], r[6], "%s%d:%s" % [r[7], was, q[0]]])
		d[r[1]] = r[5]
		d[r[2]] = {}
		d[r[3]] = []
		d[r[4]] = []
		changed = true
	while d["late"].size() > LATE_MAX:
		d["late"].pop_front()
	return changed


# Counts the round's events toward today's and this week's quests; returns the ones just finished: [[text, xp]...].
static func _count_quests(ev: Dictionary) -> Array:
	var d := data()
	_roll()
	var done := []
	for pair in [[false, "qd", "qd_done", DAILY_QUEST_XP], [true, "qw", "qw_done", WEEKLY_QUEST_XP]]:
		for q in quests(pair[0]):
			var n := clampi(int(ev.get(q[2], 0)), 0, CATCH_CAP)
			if n <= 0 or q[0] in d[pair[2]]:
				continue
			d[pair[1]][q[0]] = int(d[pair[1]].get(q[0], 0)) + n
			if int(d[pair[1]][q[0]]) >= int(q[3]):
				d[pair[2]].append(q[0])
				done.append([q[1], pair[3]])
	return done


# Today's or this week's quests with how far along you are: [[text, have, need, done, claimed, key], ...] (key: what
# claim() takes).
static func quest_status(weekly: bool) -> Array:
	if _roll():
		save()
	var d := data()
	var counts: Dictionary = d["qw"] if weekly else d["qd"]
	var finished: Array = d["qw_done"] if weekly else d["qd_done"]
	var claimed: Array = d["qw_claimed"] if weekly else d["qd_claimed"]
	var out := []
	for q in quests(weekly):
		out.append([q[1], mini(int(counts.get(q[0], 0)), int(q[3])), q[3], q[0] in finished, q[0] in claimed,
				("w:" if weekly else "d:") + q[0]])
	return out


# Quests finished on an earlier day or week and not claimed yet: [[text, xp, key], ...].
static func late_quests() -> Array:
	if _roll():
		save()
	var out := []
	for e in data()["late"]:
		if typeof(e) == TYPE_ARRAY and e.size() == 3:
			out.append([str(e[0]), clampi(int(e[1]), 0, WEEKLY_QUEST_XP), "late:" + str(e[2])])
	return out


# How many finished quests are waiting to be claimed.
static func claimable() -> int:
	var n := late_quests().size()
	for w in [false, true]:
		for q in quest_status(w):
			if q[3] and not q[4]:
				n += 1
	return n


# The claim button (Ted, Dec 14): pays a finished quest's XP, once. Returns the XP paid, 0 if there was nothing to
# claim. The quest must already be finished by the host's events (apply_award); this only moves its XP in, as the award
# itself did before claiming existed.
static func claim(key: String, owned_extra: int) -> int:
	if _roll():
		save()
	var d := data()
	var xp := 0
	if key.begins_with("late:"):
		var tag := key.substr(5)
		for i in d["late"].size():
			var e = d["late"][i]
			if typeof(e) == TYPE_ARRAY and e.size() == 3 and str(e[2]) == tag:
				xp = clampi(int(e[1]), 0, WEEKLY_QUEST_XP)
				d["late"].remove_at(i)
				break
	elif key.begins_with("d:") or key.begins_with("w:"):
		var weekly := key.begins_with("w:")
		var id := key.substr(2)
		var done: Array = d["qw_done"] if weekly else d["qd_done"]
		var claimed: Array = d["qw_claimed"] if weekly else d["qd_claimed"]
		if id in done and not id in claimed:
			claimed.append(id)
			xp = WEEKLY_QUEST_XP if weekly else DAILY_QUEST_XP
	if xp > 0:
		add_xp(xp, owned_extra)
		save()
	return xp


# Seconds until the day's (or the week's) quests change: midnight UTC, weeks from Monday.
static func seconds_left(weekly: bool) -> int:
	var end := ((this_week() + 1) * 7 - 3) if weekly else (today() + 1)
	return maxi(0, int(end * 86400.0 - Time.get_unix_time_from_system()))


# The round-end screen's line when a round paid nobody XP (Ted, Dec 14: "it can just say that on the screen after each
# round, so they know that no xp was received, and they need another person to play with"). "" when it paid.
static func no_xp_note(players: int, test_round: bool, solo_round: bool) -> String:
	if test_round or (players >= MIN_PLAYERS and not solo_round):
		return ""
	if players >= MIN_PLAYERS:
		return "No XP this round: a solo round doesn't earn any."
	var more := MIN_PLAYERS - players
	return "No XP this round: it takes %d players. Find %s to play with!" % [MIN_PLAYERS, "1 more person" if more == 1 else "%d more people" % more]
