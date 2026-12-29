# Today's and this week's quests: on the page behind your name plate (menu_play.gd "me"; till Dec 28 at the left of the main menu and
# the lobby). How many are waiting to be claimed stands on the plate, on every page. Ted, Dec 14: "Once the quest is complete, the
# player can just click a verification button... and then they'll get whatever the reward is".
#   - your level and its bar, and a button for the voucher a level has given you (menu_wardrobe.gd's three choices), and for a special
#     one (any single piece, your pick) while it is unspent;
#   - each quest with how far along you are; a finished one has a Claim button that pays its XP (Progress.claim, once);
#   - quests finished on an earlier day or week and never claimed stay here to claim ("Finished earlier").
# Nothing here can make a quest finish: only the host's awards count toward them (progress.gd's header).
extends HBoxContainer

const Progress = preload("res://scripts/progress.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Kit = preload("res://scripts/menu_kit.gd")

const GREEN := Color(0.6, 1.0, 0.6)

var voucher := Callable()         # opens the voucher waiting (menu_wardrobe.gd)
var special := Callable()         # ...and the special one
var more: Array[Control] = []     # (the page's own, under the level: the player's name)
var _level: VBoxContainer
var _list: VBoxContainer
var _sig := ""
var _poll := 0.0
var _said := ""                   # "+120 XP" for a moment after a claim
var _said_until := 0.0


func _ready() -> void:
	name = "QuestPanel"
	add_theme_constant_override("separation", roundi(Kit.r(24)))
	_level = Kit.col(14)
	var left := Kit.col(20)
	left.add_child(_level)
	for c in more:
		left.add_child(c)
	var side := Kit.panel(Kit.scroll(left, "level", 6.0), "panel_hv", Vector2(24, 24))
	side.custom_minimum_size.x = Kit.r(620)
	add_child(side)
	_list = Kit.col(14)
	add_child(Kit.fill(Kit.panel(Kit.scroll(_list, "quests", 6.0), "panel", Vector2(34, 18))))
	refresh()


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.5
		var s := _signature()
		if s != _sig:
			refresh()


# What the panel shows, as a string: rebuilt only when this changes (an award came in, a claim, a new day, a minute
# off the clock).
func _signature() -> String:
	var d := Progress.data()
	return var_to_str([int(d["level"]), int(d["xp"]), int(d["vouchers"]), Progress.choices_left(), Progress.quest_status(false), Progress.quest_status(true),
			Progress.late_quests(), Progress.seconds_left(false) / 60, _said != "" and Time.get_ticks_msec() / 1000.0 < _said_until])


func refresh() -> void:
	if _list == null:
		return
	_sig = _signature()
	for box in [_level, _list]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var d := Progress.data()
	var cost := Progress.level_cost(Unlocks.owned_extra() + int(d["vouchers"]))
	var top := Kit.title("Level %d" % int(d["level"]), 64.0, "hv")
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_level.add_child(top)
	_level.add_child(_bar(int(d["xp"]), cost))
	var claimed := _said != "" and Time.get_ticks_msec() / 1000.0 < _said_until
	_level.add_child(Kit.label(_said if claimed else "%d of %d XP. Each level brings a voucher." % [int(d["xp"]), cost], 26.0, Kit.GOLD if claimed else Kit.DIM, true))
	if int(d["vouchers"]) > 0:
		var n := int(d["vouchers"])
		var vb := Kit.btn("Use your voucher" if n == 1 else "Use a voucher (%d)" % n, func(): if voucher.is_valid(): voucher.call(), "go",
				false, "Pick one of three things, and keep it")
		vb.name = "Voucher"
		vb.custom_minimum_size.y = Kit.r(70)
		_level.add_child(vb)
	if Progress.choices_left() > 0:
		var n := Progress.choices_left()
		var sb := Kit.btn("Use your special voucher" if n == 1 else "Use a special voucher (%d)" % n, func(): if special.is_valid(): special.call(), "go",
				false, "One piece, your pick")
		sb.name = "Special"
		sb.custom_minimum_size.y = Kit.r(70)
		_level.add_child(sb)
	_section("Today", "hv", Progress.seconds_left(false))
	for q in Progress.quest_status(false):
		_row(str(q[0]), q[1], q[2], q[3], q[4], str(q[5]), Progress.DAILY_QUEST_XP)
	_section("This week", "hl", Progress.seconds_left(true))
	for q in Progress.quest_status(true):
		_row(str(q[0]), q[1], q[2], q[3], q[4], str(q[5]), Progress.WEEKLY_QUEST_XP)
	var late := Progress.late_quests()
	if not late.is_empty():
		_section("Finished earlier", "mint", -1)
		for q in late:
			_row(str(q[0]), 1, 1, true, false, str(q[2]), int(q[1]))


func _bar(xp: int, cost: int) -> Control:
	var bar := ProgressBar.new()
	bar.max_value = cost
	bar.value = xp
	bar.show_percentage = false
	bar.custom_minimum_size.y = Kit.r(22)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in [["fill", Color("ff9a3c")], ["background", Color("1b1024")]]:
		var b := StyleBoxFlat.new()
		b.bg_color = s[1]
		b.set_corner_radius_all(roundi(Kit.r(11)))
		bar.add_theme_stylebox_override(s[0], b)
	return bar


func _section(text: String, look: String, left: int) -> void:
	var row := Kit.row(14)
	_list.add_child(row)
	var t := Kit.title(text, 42.0, look)
	row.add_child(t)
	if left >= 0:
		row.add_child(Kit.label("new ones in " + _span(left), 26.0, Kit.DIM))


func _row(text: String, have, need, done: bool, claimed: bool, key: String, xp: int) -> void:
	var row := Kit.row(24)
	row.custom_minimum_size.y = Kit.r(62)
	_list.add_child(row)
	row.add_child(Kit.fill(Kit.label(text, 28.0, Kit.DIM if claimed else Kit.CREAM, true)))
	if claimed:
		row.add_child(Kit.label("Claimed", 26.0, Color(GREEN, 0.8)))
	elif done:
		var b := Kit.btn("Claim %d XP" % xp, func(): claim(key), "go", false, "Quest done: collect its XP")
		b.name = "Claim"
		b.set_meta("key", key)
		row.add_child(b)
	else:
		row.add_child(Kit.label("%d XP" % xp, 24.0, Color(Kit.DIM, 0.55)))
		row.add_child(Kit.label("%d / %d" % [int(have), int(need)], 28.0, Kit.DIM))
	_list.add_child(Kit.line())


# A Claim button (tests call it too): the quest's XP, once; the panel redraws after this click is done.
func claim(key: String) -> int:
	var xp := Unlocks.claim_quest(key)
	if xp > 0:
		_said = "+%d XP" % xp + (". Voucher ready!" if int(Progress.data()["vouchers"]) > 0 else "")
		_said_until = Time.get_ticks_msec() / 1000.0 + 4.0
	refresh.call_deferred()   # (never free the button inside its own pressed signal)
	return xp


static func _span(s: int) -> String:
	var n := maxi(1, s / 86400 if s >= 86400 else s / 3600 if s >= 3600 else s / 60)
	return "%d %s%s" % [n, "day" if s >= 86400 else "hour" if s >= 3600 else "minute", "" if n == 1 else "s"]
