# Clicking back into the game's window (Dec 26: "it never works ... until I hit alt-tab"): the mouse is let go when another window comes to
# the front, and only taken again when ours is in front with every button up. The window is a stand-in that does what the engine does on
# Windows (display_server_windows.cpp: on a click it takes a mouse that is still held at once, button down or not).
#   godot --headless -s res://tests/test_mouse_hold.gd
extends SceneTree

const Hold = preload("res://scripts/mouse_hold.gd")
const HELD := Input.MOUSE_MODE_CAPTURED
const FREE := Input.MOUSE_MODE_VISIBLE

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


class FakeWindow:
	var mode := FREE
	var front := true
	var down := false
	var yanks := 0       # the pointer thrown to the middle with a button down
	var stolen := 0      # ...or taken from another window
	func put(m: int) -> void:
		if m != mode:
			mode = m
			_take()
	func _take() -> void:
		if mode == HELD:
			yanks += int(down)
			stolen += int(not front)
	func click_back() -> void:
		down = true
		front = true
		_take()


func _pair(own: bool) -> Array:
	var w := FakeWindow.new()
	var h := Hold.new()
	h.in_front = func() -> bool: return w.front
	h.pressed = func() -> bool: return w.down
	h.put = w.put
	h.now = func() -> int: return w.mode
	return [w, h if own else null]


func _frames(h: Node, n: int) -> void:
	for i in n:
		h._process(1.0 / 60.0)


func _initialize() -> void:
	# the old way, for comparison: held all along
	var w: FakeWindow = _pair(false)[0]
	w.put(HELD)
	w.front = false
	w.click_back()
	check(w.yanks == 1, "(the old way the pointer was thrown to the middle in the middle of the click)")

	var p := _pair(true)
	w = p[0]
	var h: Node = p[1]
	h.want(HELD)
	check(w.mode == HELD and not h.waits, "playing, in front: the mouse is ours at once")
	w.front = false
	h.gone_back()
	check(w.mode == FREE, "another window in front: it is let go")
	_frames(h, 60)
	check(w.mode == FREE, "...and stays free there")
	w.click_back()
	_frames(h, 60)
	check(w.mode == FREE and w.yanks == 0, "clicked, the button still down (or the window dragged by its title bar): not taken yet")
	w.down = false
	_frames(h, 2)
	check(w.mode == FREE, "...nor in the very moment it comes up")
	_frames(h, 10)
	check(w.mode == HELD and w.yanks == 0 and w.stolen == 0, "the button up: ours again, and the pointer was never thrown about")
	w.front = false
	h.gone_back()
	w.front = true
	_frames(h, 10)
	check(w.mode == HELD, "alt-tab and back, no click: ours again")
	# a round begins while we're in another window
	h.want(FREE)
	w.front = false
	h.gone_back()
	h.want(HELD)
	_frames(h, 60)
	check(w.mode == FREE and w.stolen == 0, "a round that begins meanwhile doesn't take the mouse from the other window")
	w.click_back()
	w.down = false
	_frames(h, 10)
	check(w.mode == HELD, "...it does once we're back")
	# a menu opens meanwhile
	w.front = false
	h.gone_back()
	h.want(FREE)
	w.click_back()
	w.down = false
	_frames(h, 60)
	check(w.mode == FREE, "a menu that opened meanwhile keeps it free")
	h.free()
	_game.call_deferred()


# The game itself: it goes through that, and the click that brings the window back does nothing else.
func _game() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	check(main.mouse_hold.is_inside_tree(), "the game has it running")
	for f in ["main.gd", "player.gd"]:
		check(not FileAccess.get_file_as_string("res://scripts/" + f).contains("Input.mouse_mode = "), "%s never takes the mouse past it" % f)
	print("%d failed" % failures)
	quit(1 if failures > 0 else 0)
