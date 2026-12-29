# Between rounds online: the countdown to the next round, and who is ready (Ted, Dec 21: "After every round, if there are 3+ people in
# the lobby, a 30second timer should start before the round just starts on its own... All players will have an option to 'ready'
# themselves, and if everyone is 'ready'... the round just starts a little early"). Only a picture of what the host says: the host
# decides everything (net_game.gd, "the next round by itself").
#   - the lobby shows it itself, on its big button (menu_lobby.gd);
#   - on another page, or with the Wardrobe or Settings over the lobby: one line at the top, so the round is no surprise. This node.
extends PanelContainer

const Kit = preload("res://scripts/menu_kit.gd")
const LAST := 10.0           # seconds left when the clock turns orange
enum { OFF, COUNTING, HELD }   # HELD: it would count, but somebody's game is still loading the map (net_game NEXT_*)

var main
var kind := OFF
var ready_names: Array = []
var waiting := 0             # players still loading the map (HELD)
var _ends_at := 0.0          # by this game's own clock
var _click_after := 0.0      # (the host takes a few clicks a second at most: no use sending more)
var _shown := ""             # what is on screen now: written only when it changes
var _line: Label


func _ready() -> void:
	name = "NextRound"
	set_meta("over_menus", true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line = Label.new()
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_line)
	visible = false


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
			and not (main.menus.at("lobby") and main.menus.visible) \
			and not (main.vote_screen != null and main.vote_screen.visible)   # (it has a Ready button of its own)


func refresh() -> void:
	if _line == null:
		return
	var want := _wanted()
	if want != visible:
		visible = want
		_shown = ""
	if not want:
		return
	var secs := ceili(seconds_left())
	var names: Array = main.lobby_names
	var now := "%s|%s|%s|%s|%s|%s|%s" % [kind, secs, get_viewport_rect().size, ready_names, waiting, names, main.menus.visible]
	if now == _shown:
		return
	_shown = now
	var count := "%d of %d ready" % [names.filter(func(n): return n in ready_names).size(), names.size()]
	var clock := "%d:%02d" % [secs / 60, secs % 60]
	var held := "Waiting for the map to load" + ("  (%d player%s)" % [waiting, "" if waiting == 1 else "s"] if waiting > 0 else "")
	Kit.measure(get_viewport_rect().size, main.ui_scale)
	add_theme_stylebox_override("panel", Kit.box("dark", 12.0, Vector2(24, 12)))
	_line.add_theme_font_override("font", Kit.TitleArt.ui_font())
	_line.add_theme_font_size_override("font_size", Kit.f(26.0))
	_line.add_theme_color_override("font_color", Kit.HOT if kind == COUNTING and secs <= LAST else Kit.CREAM)
	_line.text = ("Next round in %s" % clock if kind == COUNTING else held) + "     " + count
	move_to_front()   # (the Wardrobe and Settings are opened under it)
	reset_size()
	_place.call_deferred()


func _place() -> void:
	reset_size()
	var screen := get_viewport_rect().size
	# (at the top over the Wardrobe and Settings; at the foot of a menu's page, whose way back stands at the top)
	position = Vector2(roundf((screen.x - size.x) * 0.5), screen.y - size.y - Kit.r(14) if main.menus.visible else Kit.r(10))
