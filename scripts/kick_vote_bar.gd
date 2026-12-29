# The bar of a vote to kick somebody (kick_vote.gd): one line at the top, two keys, nothing to click. Only what the host's game says.
extends PanelContainer

const Keybinds = preload("res://scripts/keybinds.gd")

var main
var _line: Label


func _ready() -> void:
	name = "KickVoteBar"
	set_meta("over_menus", true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20   # (over the lobby and the other windows)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.05, 0.11, 0.94)
	box.border_color = Color(1.0, 0.72, 0.35)
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(8)
	box.content_margin_left = 18
	box.content_margin_right = 18
	add_theme_stylebox_override("panel", box)
	_line = Label.new()
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_font_size_override("font_size", 20)
	add_child(_line)
	visible = false


func _vote() -> Dictionary:
	return main.net.kick_vote.shown if main.mode == "online" and main.net != null and not main.building_online else {}


func _process(_delta: float) -> void:
	var v := _vote()
	visible = not v.is_empty()
	if not visible:
		return
	var left := "%d s" % ceili(maxf(v["ends"] - Time.get_ticks_msec() / 1000.0, 0.0))
	var count := "%d of %d needed" % [v["yes"], v["need"]]
	var text := "Vote: kick %s?     %s     %s" % [v["who"], count, left]
	match v["part"]:
		1: text = "Vote: kick %s?     [%s] Yes     [%s] No     %s     %s" % [v["who"], Keybinds.key_name("vote_yes"), Keybinds.key_name("vote_no"), count, left]
		2: text = "Vote: kick %s?     You have voted     %s     %s" % [v["who"], count, left]
		3: text = "The others are voting on whether to kick you.     %s" % left
	if text != _line.text:
		_line.text = text
		reset_size()
	position = Vector2((get_viewport_rect().size.x - size.x) * 0.5, 58.0)   # (under the clock)


func _unhandled_input(event: InputEvent) -> void:
	if _vote().get("part", 0) != 1 or main.menus.has_page("settings") or main.menus.base == "over" or main.chat_edit.visible:   # ("over": a lesson lies over it)
		return
	for yes in [true, false]:
		if event.is_action_pressed("vote_yes" if yes else "vote_no"):
			main.net.kick_vote.answer(yes)
			get_viewport().set_input_as_handled()
			return
