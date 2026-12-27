extends Node
# When the game holds the mouse: while you play and its window is the one in front, never otherwise.
#
# Dec 26: "If I am tabbed out of the game, and try to click back into H&H, it never works ... until I hit alt-tab". A mouse still held when the
# window goes to the back is taken again by the engine the moment the window is clicked, in the MIDDLE of that click: the pointer
# jumps to the window's middle with the button down, so a click on the title bar flings the window away, and the click itself threw a
# blessing or changed your shape. A round that began while you were in another window took the mouse from that one, too.
# So it is let go when the window goes to the back, and taken again once it is in front with every button up.
# tests/test_mouse_hold.gd plays the clicks through; the window's own part can't be seen without one.

const QUIET := 0.08         # s in front with no button down before the mouse is taken again (first guess)

var wanted := Input.MOUSE_MODE_VISIBLE
var waits := false          # taken as soon as it may be
var _quiet := 0.0

# (the test puts its own in)
var in_front := func() -> bool: return get_window().has_focus()
var pressed := func() -> bool: return DisplayServer.mouse_get_button_state() != 0
var put := func(mode: int) -> void: Input.mouse_mode = mode as Input.MouseMode
var now := func() -> int: return Input.mouse_mode


func want(mode: int) -> void:
	wanted = mode
	_quiet = 0.0
	waits = mode == Input.MOUSE_MODE_CAPTURED and not in_front.call()
	put.call(Input.MOUSE_MODE_VISIBLE if waits else mode)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		gone_back()


# The window isn't in front any more (Creative holds the mouse as well, while you fly: that begins again with its own button).
func gone_back() -> void:
	waits = wanted == Input.MOUSE_MODE_CAPTURED
	_quiet = 0.0
	if now.call() == Input.MOUSE_MODE_CAPTURED:
		put.call(Input.MOUSE_MODE_VISIBLE)


func _process(delta: float) -> void:
	if not waits:
		return
	if not in_front.call() or pressed.call():
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet >= QUIET:
		waits = false
		put.call(wanted)
