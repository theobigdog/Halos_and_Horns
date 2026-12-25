# Keeping cheaters and jerks out (Dec 25): who is banned, what may be said, how fast somebody may talk to the host, and
# the reports players write. What the host refuses in play itself (speed, walls, skills...) is net_game.gd's.
#
# WHO SOMEBODY IS. A name proves nothing, so a ban goes by "keys", each a kind and a value: "install:..." and "ip:...".
#   - install: a random number each copy of the game makes for itself and says when it joins. Whoever deletes the file (or
#     writes their own game) is somebody new: it stops the lazy, not the determined. Nothing better exists without accounts.
#   - ip: only for a game hosted directly. Through the relay the host never sees an address. A house shares one.
#   - steam: once the game is on Steam, net_game._keys_of adds "steam:<id>", from a ticket Steam has confirmed, never from
#     what the player's game says it is. That one can't be made up. Nothing else here has to change.
# Only fingerprints (SHA-256) are kept, never the number or the address itself.
extends RefCounted

const SafeFile = preload("res://scripts/safe_file.gd")

static var BANS_PATH := "user://bans.cfg"
static var ID_PATH := "user://player_id.txt"
static var REPORTS_DIR := "user://reports"

const MOST_BANS := 2000
const MOST_REPORTS := 200       # files kept; the oldest go first
const REPORT_CHAT_LINES := 60


# ---------- who somebody is ----------

static func my_install() -> String:
	var had := FileAccess.get_file_as_string(ID_PATH).strip_edges() if FileAccess.file_exists(ID_PATH) else ""
	if good_install(had):
		return had
	var made := Crypto.new().generate_random_bytes(16).hex_encode()
	var f := FileAccess.open(ID_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(made)
	return made


static func good_install(v) -> bool:
	return typeof(v) == TYPE_STRING and v.length() == 32 and v.is_valid_hex_number()


static func key(kind: String, value: String) -> String:
	return "%s:%s" % [kind, ("halos-and-horns|%s|%s" % [kind, value.to_lower()]).sha256_text().substr(0, 40)]


# An address everybody in one house (or on this computer) has says nothing about who it is.
static func public_ip(ip: String) -> bool:
	if ip == "" or ip == "::1" or ip.begins_with("127.") or ip.begins_with("10.") or ip.begins_with("192.168.") or ip.begins_with("169.254."):
		return false
	var low := ip.to_lower()
	if low.begins_with("fe80:") or low.begins_with("fc") or low.begins_with("fd"):
		return false
	if low.begins_with("::ffff:"):
		return public_ip(low.trim_prefix("::ffff:"))
	if ip.begins_with("172."):
		var second := int(ip.get_slice(".", 1))
		return second < 16 or second > 31
	return true


# ---------- bans ----------

static var _bans: Array = []     # [{"name", "keys", "why", "at"}], oldest first
static var _bans_from := ""      # the file they were read from


static func bans() -> Array:
	if _bans_from != BANS_PATH:
		_bans_from = BANS_PATH
		_bans = []
		var cfg := ConfigFile.new()
		if SafeFile.load_config(cfg, BANS_PATH):
			var list = cfg.get_value("bans", "list", [])
			if typeof(list) == TYPE_ARRAY:
				for b in list:
					if typeof(b) == TYPE_DICTIONARY and typeof(b.get("keys")) == TYPE_ARRAY and not b["keys"].is_empty():
						_bans.append({"name": str(b.get("name", "?")).substr(0, 16), "keys": b["keys"].map(func(k): return str(k)),
								"why": str(b.get("why", "")).substr(0, 120), "at": str(b.get("at", ""))})
	return _bans


static func _write_bans() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("bans", "list", _bans)
	if not SafeFile.save_config(cfg, BANS_PATH):
		push_warning("couldn't save the list of banned players")


static func ban(player_name: String, keys: Array, why: String) -> bool:
	if keys.is_empty():
		return false
	bans()
	_bans.append({"name": player_name, "keys": keys.duplicate(), "why": why.substr(0, 120), "at": Time.get_datetime_string_from_system(false, true)})
	while _bans.size() > MOST_BANS:
		_bans.pop_front()
	_write_bans()
	return true


static func banned(keys: Array) -> bool:
	for b in bans():
		for k in keys:
			if k in b["keys"]:
				return true
	return false


static func unban(index: int) -> void:
	if index >= 0 and index < bans().size():
		_bans.remove_at(index)
		_write_bans()


# By name, for the chat command: the newest of that name. False: nobody of that name is banned.
static func unban_name(player_name: String) -> bool:
	for i in range(bans().size() - 1, -1, -1):
		if str(_bans[i]["name"]).to_lower() == player_name.to_lower():
			unban(i)
			return true
	return false


# ---------- how much somebody may send ----------
# A bucket that fills by `rate` a second up to `most` and loses one for each thing done. (A line that stood still hands over
# all it held at once: that is what `most` is for.) `store`: where it is kept.
static func allowed(store: Dictionary, what: String, rate: float, most: float, t: float) -> bool:
	var b: Array = store.get(what, [most, t])
	var left := minf(float(b[0]) + maxf(t - float(b[1]), 0.0) * rate, most)
	var ok := left >= 1.0
	store[what] = [left - 1.0 if ok else left, t]
	return ok


# ---------- what may be said ----------
# Chat is one line of ordinary text. A line break in it drew a second line that looked as if somebody else had said it,
# invisible and right-to-left marks turn a name or a line about, and piled-up accents cover the lines above and below.
const MOST_ACCENTS := 2

static func clean_text(text: String, most := 120) -> String:
	var out := ""
	var accents := 0
	for ch in text.substr(0, most * 4):
		var c := ch.unicode_at(0)
		if c == 9 or c == 10 or c == 13 or c == 0x85 or c == 0x2028 or c == 0x2029:
			out += " "
			continue
		if c < 32 or (c >= 127 and c < 160) or c == 0xAD or c == 0x61C or c == 0x180E or (c >= 0x200B and c <= 0x200F) \
				or (c >= 0x202A and c <= 0x202E) or (c >= 0x2060 and c <= 0x206F) or c == 0xFEFF or (c >= 0xE0000 and c <= 0xE007F):
			continue
		if (c >= 0x300 and c <= 0x36F) or (c >= 0x483 and c <= 0x489) or (c >= 0x1AB0 and c <= 0x1AFF) or (c >= 0x1DC0 and c <= 0x1DFF) \
				or (c >= 0x20D0 and c <= 0x20FF) or (c >= 0xFE20 and c <= 0xFE2F):
			accents += 1
			if accents > MOST_ACCENTS:
				continue
		else:
			accents = 0
		out += ch
	return out.strip_edges().substr(0, most)


# ---------- reports ----------
# Nobody runs a server for this game, so a report is a text file on the computer of whoever made it, and one on the host's
# with what the host saw. Nothing is sent anywhere else: they can be sent on by hand.
static var chat_kept: Array = []

static func heard(line: String) -> void:
	chat_kept.append("[%s] %s" % [Time.get_time_string_from_system(), line])
	while chat_kept.size() > REPORT_CHAT_LINES:
		chat_kept.pop_front()


static func write_report(about: String, by: String, why: String, facts: Array) -> String:
	DirAccess.make_dir_recursive_absolute(REPORTS_DIR)
	var files := Array(DirAccess.get_files_at(REPORTS_DIR)).filter(func(f): return f.begins_with("report_"))
	files.sort()
	while files.size() >= MOST_REPORTS:
		DirAccess.remove_absolute(REPORTS_DIR.path_join(files.pop_front()))
	var safe := ""
	for ch in about.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			safe += ch
	var stem := "report_%s_%s" % [Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_"), safe if safe != "" else "player"]
	var path := REPORTS_DIR.path_join(stem + ".txt")
	var n := 2
	while FileAccess.file_exists(path):
		path = REPORTS_DIR.path_join("%s_%d.txt" % [stem, n])
		n += 1
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_line("Halos & Horns: a report about %s" % about)
	f.store_line("Written: %s" % Time.get_datetime_string_from_system(false, true))
	f.store_line("Reported by: %s" % by)
	f.store_line("Why: %s" % (why if why != "" else "(no reason given)"))
	f.store_line("")
	for line in facts:
		f.store_line(str(line))
	f.store_line("")
	f.store_line("The last chat lines on this computer:")
	for line in chat_kept:
		f.store_line("  " + line)
	return path
