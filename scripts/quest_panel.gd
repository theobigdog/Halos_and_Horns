# Today's and this week's quests, always on show at the left of the main menu and the lobby (Ted, Dec 14: "For the
# Dailies and Weeklies, I am of the opinion that they should always be shown on the menu screen and the Lobby screen, on
# the left side for both. Once the quest is complete, the player can just click a verification button... and then
# they'll get whatever the reward is").
#   - your level and its bar, and "Voucher ready" when a level has given you one (voucher_panel.gd's picker);
#   - each quest with how far along you are; a finished one has a Claim button that pays its XP (Progress.claim, once);
#   - quests finished on an earlier day or week and never claimed stay here to claim ("Finished earlier").
# Nothing here can make a quest finish: only the host's awards count toward them (progress.gd's header).
# Main menu: bottom left (the logo is top left). Lobby: top left (its chat is bottom left). Hidden whenever neither
# panel is up, or while the lobby's Game rules editor is open over it.
extends PanelContainer

const Progress = preload("res://scripts/progress.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const VoucherPanel = preload("res://scripts/voucher_panel.gd")
const TitleArt = preload("res://scripts/title_art.gd")

const GOLD := Color(1.0, 0.82, 0.38)
const GREEN := Color(0.6, 1.0, 0.6)
const DIM := Color(1, 1, 1, 0.55)
const MARGIN := 16.0
const WIDTH := 400.0

var main                          # main.gd (null in a test: always shown, never moved)
var _box: VBoxContainer
var _sig := ""
var _poll := 0.0
var _said := ""                   # "+120 XP" for a moment after a claim
var _said_until := 0.0


func _ready() -> void:
	name = "QuestPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	if DisplayServer.get_name() != "headless":
		theme = TitleArt.menu_theme()
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4)
	add_child(margin)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = WIDTH
	_box.add_theme_constant_override("separation", 6)
	margin.add_child(_box)
	visible = false
	refresh()


func _process(delta: float) -> void:
	var want := _wanted()
	if want != visible:
		visible = want
		if want:
			_sig = ""   # (fresh as it comes up: an award may have come in meanwhile)
	if not visible:
		return
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.5
		var s := _signature()
		if s != _sig:
			refresh()
	_place()


func _wanted() -> bool:
	if main == null:
		return true
	if main.menu_panel == null or main.lobby_panel == null:
		return false
	if main.rules_panel != null and main.rules_panel.visible:
		return false
	return main.menu_panel.visible or main.lobby_panel.visible


func _place() -> void:
	if main == null:
		return
	var vs := get_viewport_rect().size
	if main.menu_panel.visible:
		position = Vector2(maxf(MARGIN, vs.x * 0.03), vs.y - size.y - MARGIN)
	else:
		position = Vector2(MARGIN, MARGIN)


# What the panel shows, as a string: rebuilt only when this changes (an award came in, a claim, a new day, a minute
# off the clock).
func _signature() -> String:
	var d := Progress.data()
	return var_to_str([int(d["level"]), int(d["xp"]), int(d["vouchers"]), Progress.choices_left(), Progress.quest_status(false), Progress.quest_status(true),
			Progress.late_quests(), Progress.seconds_left(false) / 60, _said != "" and Time.get_ticks_msec() / 1000.0 < _said_until])


func refresh() -> void:
	if _box == null:
		return
	_sig = _signature()
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var d := Progress.data()
	var top := HBoxContainer.new()
	_box.add_child(top)
	var title := _label("QUESTS", 15, Color(1.0, 0.8, 0.45, 0.9))
	if DisplayServer.get_name() != "headless":
		title.add_theme_font_override("font", TitleArt.spaced(TitleArt.ui_font(), 4))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var mine := Button.new()   # (Dec 26: how many of each piece you own, for trading one day)
	mine.name = "Mine"
	mine.text = "My pieces"
	mine.tooltip_text = VoucherPanel.OWNED_TIP
	mine.focus_mode = Control.FOCUS_NONE
	mine.pressed.connect(func(): VoucherPanel.open_panel(self, Callable(), "owned"))
	top.add_child(mine)
	if int(d["vouchers"]) > 0:
		var vb := Button.new()
		vb.name = "Voucher"
		vb.text = "Voucher ready" + (" (%d)" % int(d["vouchers"]) if int(d["vouchers"]) > 1 else "")
		vb.tooltip_text = "Pick one of three things, and keep it"
		vb.add_theme_color_override("font_color", GOLD)
		vb.focus_mode = Control.FOCUS_NONE
		vb.pressed.connect(func(): VoucherPanel.open_panel(self, Callable(), "voucher"))
		top.add_child(vb)
	if Progress.choices_left() > 0:   # (a row of its own: three buttons beside the title are wider than the panel)
		var sb := Button.new()
		sb.name = "Special"
		sb.text = "Special voucher: one piece, your pick"
		sb.add_theme_color_override("font_color", GOLD)
		sb.focus_mode = Control.FOCUS_NONE
		sb.pressed.connect(func(): VoucherPanel.open_choice(self))
		_box.add_child(sb)
	_box.add_child(VoucherPanel.level_bar())
	if _said != "" and Time.get_ticks_msec() / 1000.0 < _said_until:
		_box.add_child(_label(_said, 18, GOLD))
	_section("Today", Progress.DAILY_QUEST_XP, Progress.seconds_left(false))
	for q in Progress.quest_status(false):
		_row(str(q[0]), q[1], q[2], q[3], q[4], str(q[5]), Progress.DAILY_QUEST_XP)
	_section("This week", Progress.WEEKLY_QUEST_XP, Progress.seconds_left(true))
	for q in Progress.quest_status(true):
		_row(str(q[0]), q[1], q[2], q[3], q[4], str(q[5]), Progress.WEEKLY_QUEST_XP)
	var late := Progress.late_quests()
	if not late.is_empty():
		_section("Finished earlier", 0, -1)
		for q in late:
			_row(str(q[0]), 1, 1, true, false, str(q[2]), int(q[1]))
	reset_size.call_deferred()


func _section(text: String, xp: int, left: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	var t := _label(text + ("  ·  +%d XP each" % xp if xp > 0 else ""), 16, Color(1.0, 0.88, 0.62))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	if left >= 0:
		row.add_child(_label("new in " + _span(left), 13, DIM))


func _row(text: String, have, need, done: bool, claimed: bool, key: String, xp: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_box.add_child(row)
	var t := _label(text, 15, DIM if claimed else Color(1, 1, 1, 0.92), true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	if claimed:
		row.add_child(_label("Claimed", 14, Color(GREEN, 0.7)))
	elif done:
		var b := Button.new()
		b.name = "Claim"
		b.text = "Claim +%d XP" % xp
		b.tooltip_text = "Quest done: collect its XP"
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_color_override("font_color", GOLD)
		b.set_meta("key", key)
		b.pressed.connect(func(): claim(key))
		row.add_child(b)
	else:
		row.add_child(_label("%d / %d" % [int(have), int(need)], 15, DIM))


# A Claim button (tests call it too): the quest's XP, once; the panel redraws after this click is done.
func claim(key: String) -> int:
	var xp := Unlocks.claim_quest(key)
	if xp > 0:
		_said = "+%d XP" % xp + ("   ·   Voucher ready!" if int(Progress.data()["vouchers"]) > 0 else "")
		_said_until = Time.get_ticks_msec() / 1000.0 + 4.0
	refresh.call_deferred()   # (never free the button inside its own pressed signal)
	return xp


static func _span(s: int) -> String:
	if s >= 86400:
		return "%dd %dh" % [s / 86400, (s % 86400) / 3600]
	if s >= 3600:
		return "%dh %02dm" % [s / 3600, (s % 3600) / 60]
	return "%dm" % maxi(1, s / 60)


static func _label(t: String, size: int, col := Color(1, 1, 1), wrap := false) -> Label:
	var l := Label.new()
	l.text = t
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
