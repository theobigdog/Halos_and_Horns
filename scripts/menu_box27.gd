# Box 27 on the menus' frame (Dec 29): the little detective game in the Truce Hall (box27_screen.gd), a page that is the whole screen.
#   main.open_box27()     from the hall's card on the map (realm_pages.gd hall()), and from the main menu only: never in a lobby or a round
# The desk is no child of its page, which is made anew with the window's size: it stands between the page and the windows, and goes when
# the page has gone, whichever way that is (a room one was let into, say). It keeps its place by itself.
# Its first stamp earns a special voucher, once ever, which can be spent right there (menu_wardrobe.gd special()).
extends RefCounted

const Progress = preload("res://scripts/progress.gd")
const SCREEN := "res://scripts/box27_screen.gd"   # (loaded when it is first wanted: it would make every start longer)

var m           # menu_frame.gd
var main
var box: Control                  # the desk, while it is open


# On the page: tells when that goes.
class Watch extends Node:
	var its

	func _exit_tree() -> void:
		its.gone.call_deferred()


func setup(frame) -> void:
	m = frame
	main = frame.main
	m.pages["box27"] = {"title": "Box 27", "bare": true, "alone": true, "shade": "none", "make": _make, "out": func(_i): leave()}


func may() -> bool:
	return m.base == "main" and main.mode == "menu" and main._map_screen == null


func open() -> void:
	if may() and not m.at("box27"):
		m.go("box27")


func _make(ui: Control, _arg) -> void:
	var w := Watch.new()
	w.its = self
	ui.add_child(w)
	if box != null:
		return
	box = load(SCREEN).open(m)
	m.move_child(box, m._over.get_index())
	box.covered = func() -> bool: return not m.windows.is_empty()
	box.closed.connect(_closed)
	box.to_map.connect(_to_map)
	box.reward = func() -> bool:
		Progress.give_choice("box27")
		return Progress.choices_left() > 0
	box.pick_reward = func(): main.menu_pages["wardrobe"].special(_spent)
	box.stamped.connect(func(kind: String): main.music.silent = kind == "solved")   # (the bell rings alone)
	box.unstamped.connect(func(): main.music.silent = false)
	main.music.hushed = true
	_still.call_deferred()


# The title's scene isn't drawn while nobody sees it. (A moment later: the map's page lets go of it as it goes.)
func _still() -> void:
	if box != null and main.title_screen != null:
		main.title_screen.hold(true)


# The arrow at the top there is none; Esc is the desk's own, one paper at a time.
func leave() -> void:
	if box != null:
		box.leave()
	else:
		_to_map()


func _closed() -> void:
	box = null
	main.music.hushed = false
	main.music.silent = false
	if main.title_screen != null:
		main.title_screen.hold(false)


func _to_map() -> void:
	if not m.at("box27"):
		return
	m._shut_all()
	m.stack.pop_back()
	if m.at("realm"):
		m.redraw()
	else:
		m.go("realm")


# Its page isn't there any more: made anew, or left for good?
func gone() -> void:
	if is_instance_valid(m) and is_instance_valid(box) and not m.at("box27"):
		box.close()


func _spent(_id: String) -> void:
	if box != null and box.ending != null and Progress.choices_left() == 0:
		box.ending.reward_taken()
