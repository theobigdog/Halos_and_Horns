# Between rounds online: the countdown to the next round, who is ready, and the Ready button (Ted, Dec 21: "After every
# round, if there are 3+ people in the lobby, a 30second timer should start before the round just starts on its own...
# All players will have an option to 'ready' themselves, and if everyone is 'ready'... the round just starts a little
# early"). Only a picture of what the host says: the host decides everything (net_game.gd, "the next round by itself").
#   - lobby: a panel at the top right, under the ping, with the button;
#   - Wardrobe or Settings open over the lobby: one line at the top, so the round doesn't start as a surprise.
extends PanelContainer

const TitleArt = preload("res://scripts/title_art.gd")
const WIDTH := 320.0
const MARGIN := 16.0
const TOP := 52.0            # (under the ping)
const LAST := 10.0           # seconds left when the clock turns orange
enum { OFF, COUNTING, HELD }   # HELD: it would count, but somebody's game is still loading the map (net_game NEXT_*)

var main
var kind := OFF
var ready_names: Array = []
var waiting := 0             # players still loading the map (HELD)
var _ends_at := 0.0          # by this game's own clock
var _click_after := 0.0      # (the host takes a few clicks a second at most: no use sending more)
var _shown := ""             # what is on screen now: written only when it changes
var _title: Label
var _clock: Label
var _who: Label
var _button: Button
var _vote: Button            # back to the vote for the next map (vote_screen.gd), put aside
var _line: Label             # the one-line version
var _box: VBoxContainer
var _margin: MarginContainer
var _slim: StyleBoxFlat


func _ready() -> void:
	name = "NextRound"
	if DisplayServer.get_name() != "headless":
		theme = TitleArt.menu_theme()
	_slim = StyleBoxFlat.new()
	_slim.bg_color = Color(0.07, 0.05, 0.11, 0.92)
	_slim.set_corner_radius_all(8)
	_slim.set_content_margin_all(6)
	_slim.content_margin_left = 16
	_slim.content_margin_right = 16
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 0)
	add_child(margin)
	_margin = margin
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	margin.add_child(_box)
	_title = _label(18, Color(1.0, 0.88, 0.62))
	_clock = _label(44, Color.WHITE)
	_who = _label(16, Color(1, 1, 1, 0.92))
	_who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button = Button.new()
	_button.toggle_mode = true
	_button.focus_mode = Control.FOCUS_NONE   # (Enter, or Space, must never ready you by accident)
	_button.custom_minimum_size.y = 46
	_button.pressed.connect(press)
	_box.add_child(_button)
	_vote = Button.new()
	_vote.text = "Vote for the next map"
	_vote.focus_mode = Control.FOCUS_NONE
	_vote.custom_minimum_size.y = 40
	_vote.pressed.connect(func():
		if main.vote_screen != null:
			main.vote_screen.come_back())
	_box.add_child(_vote)
	_line = Label.new()
	_line.add_theme_font_size_override("font_size", 18)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_line)
	visible = false


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(l)
	return l


# What the host said last.
func told(k: int, seconds: float, names: Array, loading: int) -> void:
	kind = k if k in [COUNTING, HELD] else OFF
	_ends_at = _now() + clampf(seconds, 0.0, 3600.0)
	ready_names = names
	waiting = loading
	refresh()


func seconds_left() -> float:
	return maxf(_ends_at - _now(), 0.0) if kind == COUNTING else -1.0


func is_ready_now() -> bool:
	return main.my_lobby_name() in ready_names


func press() -> void:
	_button.set_pressed_no_signal(is_ready_now())   # (it changes when the host says so)
	if kind == OFF or main.net == null or _now() < _click_after:
		return
	_click_after = _now() + 0.3
	main.net.send_ready(not is_ready_now())


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> void:
	refresh()


func _wanted() -> bool:
	return kind != OFF and main.mode == "online" and main.state == main.State.LOBBY and not main.building_online \
			and not (main.vote_screen != null and main.vote_screen.visible)   # (it has a Ready button of its own)


func refresh() -> void:
	if _box == null:
		return
	var want := _wanted()
	if want != visible:
		visible = want
		_shown = ""
	if not want:
		return
	var full: bool = main.lobby_panel.visible and not (main.rules_panel != null and main.rules_panel.visible)
	var screen := get_viewport_rect().size
	var secs := ceili(seconds_left())
	var vote: bool = main.vote_screen != null and not main.vote_screen.over
	var now := "%s|%s|%s|%s|%s|%s|%s|%s" % [kind, full, secs, screen, ready_names, waiting, main.lobby_names, vote]
	if now == _shown:
		return
	_shown = now
	var names: Array = main.lobby_names
	var mine := is_ready_now()
	var not_yet := names.filter(func(n): return not n in ready_names)
	var count := "%d of %d ready" % [names.size() - not_yet.size(), names.size()]
	var clock := "%d:%02d" % [secs / 60, secs % 60]
	var held := "Waiting for the map to load" + ("  (%d player%s)" % [waiting, "" if waiting == 1 else "s"] if waiting > 0 else "")
	var color := Color(1.0, 0.62, 0.3) if kind == COUNTING and secs <= LAST else Color.WHITE
	_box.visible = full
	_line.visible = not full
	for side in ["left", "right", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, 8 if full else 0)
	mouse_filter = Control.MOUSE_FILTER_STOP if full else Control.MOUSE_FILTER_IGNORE
	if full:
		remove_theme_stylebox_override("panel")
		_title.text = "Next round in" if kind == COUNTING else held
		_clock.visible = kind == COUNTING
		_clock.text = clock
		_clock.add_theme_color_override("font_color", color)
		_who.text = count + ("\nNot yet: " + ", ".join(not_yet) if not not_yet.is_empty() else "")
		_button.text = "You're ready!  (click: not yet)" if mine else "Ready"
		_button.tooltip_text = "When everybody is ready the round starts right away."
		_button.set_pressed_no_signal(mine)
		_vote.visible = vote
		_box.custom_minimum_size.x = clampf((screen.x - main.lobby_panel.size.x) * 0.5 - 2.0 * MARGIN - 24.0, 200.0, WIDTH)
	else:
		add_theme_stylebox_override("panel", _slim)
		_box.custom_minimum_size.x = 0.0
		_line.text = ("Next round in %s" % clock if kind == COUNTING else held) + "     " + count
		_line.add_theme_color_override("font_color", color)
		move_to_front()   # (the Wardrobe and Settings are opened under it)
	reset_size()
	_place.call_deferred()


func _place() -> void:
	reset_size()
	var screen := get_viewport_rect().size
	if _box.visible:
		position = Vector2(screen.x - size.x - MARGIN, TOP)
	else:
		position = Vector2(roundf((screen.x - size.x) * 0.5), 6.0)
