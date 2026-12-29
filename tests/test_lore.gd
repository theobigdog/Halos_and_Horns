# The Lore book (Ted, Dec 25): every chapter has its words, notes and picture and fits its pages at every size of screen, or
# scrolls there; it opens from the menus' Information, turns by keys, mouse and list, and is gone on Esc and as a round begins.
#   godot --headless -s res://tests/test_lore.gd
extends SceneTree

const Story = preload("res://scripts/lore_text.gd")
const Art = preload("res://scripts/lore_art.gd")
const SIZES := [[1280, 720, 1.0], [1920, 1080, 1.0], [2560, 1440, 1.0], [3440, 1440, 1.0], [3840, 1080, 1.0], [1920, 1200, 1.0], [1024, 768, 1.0], [1920, 1080, 1.5], [1280, 720, 1.4]]

var main
var failures := 0


func _initialize() -> void:
	seed(20261225)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func press(key: Key, on: Viewport = root) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		on.push_input(e)
	await frames(1)


func _run() -> void:
	while not main.booted:
		await process_frame
	_words()
	for s in SIZES:
		await _fits(s)
	await _menu()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- the words

func _words() -> void:
	var n := Story.CHAPTERS.size()
	check(n >= 7 and n <= 10, "seven to ten chapters (%d)" % n)
	var ids := Story.CHAPTERS.map(func(c): return c["id"])
	check(ids.all(func(id): return ids.count(id) == 1), "each with a name of its own")
	var bad := []
	var long := []
	for c in Story.CHAPTERS:
		if c["title"].strip_edges() == "" or c["page"].is_empty() or c["notes"].is_empty() or not Art.has(c["id"]):
			bad.append(c["id"])
		var count := 0
		for p: String in c["page"]:
			if p.strip_edges() == "" or p != p.strip_edges() or "  " in p:
				bad.append("%s: \"%s\"" % [c["id"], p])
			count += p.split(" ", false).size()
		for note in c["notes"]:
			if not Story.KEEPERS.has(note[0]) or note[1].strip_edges() == "":
				bad.append("%s: a note" % c["id"])
		if count > 200 or count < 60:
			long.append("%s %d" % [c["id"], count])
	check(bad.is_empty(), "every chapter has a title, words, notes and a picture (wrong: %s)" % [bad])
	check(long.is_empty(), "each is read in under a minute (up to 200 words; wrong: %s)" % [long])
	var font: Font = load("res://assets/fonts/Inter-Regular.otf")
	var odd := []
	for ch in Story.as_markdown():
		if ch != "\n" and not font.has_char(ch.unicode_at(0)) and not ch in odd:
			odd.append(ch)
	check(odd.is_empty(), "the typeface has every letter (missing: %s)" % [odd])
	check(Art.has("thumb"), "and the last page has its picture")


# ---------------------------------------------------------------- on the screen

# Everything with words in it lies inside its page, none over another; a page with too many of them for the letters' size scrolls to
# its last line, and every chapter has its button in the list.
func _fits(want: Array) -> void:
	root.size = Vector2i(want[0], want[1])
	main.set_ui_scale(want[2])
	await frames(2)
	main.menus.open("main", [], [["info", null], ["lore", null]])
	await frames(2)
	var s = main.menu_pages["info"].book
	var wrong := []
	var small := 99.0
	var scrolled := []
	for i in s.pages():
		s.go(i)
		s._settle()
		await frames(2)
		for page in [s._left, s._right]:
			wrong.append_array(_check_page(page, i))
			if page.has_meta("scroll") and page.get_meta("ends") > s._room():
				scrolled.append("%d%s by %.0f" % [i, "L" if page == s._left else "R", page.get_meta("ends") - s._room()])
				var sc: ScrollContainer = page.get_meta("scroll")
				if sc.get_v_scroll_bar().max_value < page.get_meta("ends") * s.k:
					wrong.append("%d: scrolls to %.0f of %.0f" % [i, sc.get_v_scroll_bar().max_value, page.get_meta("ends") * s.k])
		small = minf(small, s.letters_used.get(i, 99.0))
		var b: Button = main.menus._page.find_child("Chapter%d" % i, true, false)
		if b == null or not b.chosen or b.text != s.called(i):
			wrong.append("list: no button for %d" % i)
	var over: String = main.menus.overflow()
	check(wrong.is_empty() and over == "", "%dx%d at %.0f %%: all %d pages fit, letters from %.1f, longer than a page: %s (wrong: %s %s)" % [want[0], want[1], want[2] * 100, s.pages(), small, scrolled, wrong, over])
	check(small >= 24.0, "...with letters as big as the menus' own")


func _check_page(page: Control, i: int) -> Array:
	var out := []
	var rects := []
	var sheet: Control = page.get_meta("scroll") if page.has_meta("scroll") else null
	for l: Control in page.find_children("*", "Control", true, false):
		if not (l is Label or l is Button or l is Art) or l.is_queued_for_deletion():
			continue
		var on_sheet: bool = sheet != null and sheet.is_ancestor_of(l)   # (how long that is, is not the page's business)
		var on: Control = sheet.get_child(0) if on_sheet else page
		var r := Rect2(l.global_position - on.global_position, l.size)
		if not Rect2(Vector2.ZERO, on.size).grow(0.6).encloses(r) or l.get_minimum_size().x > l.size.x + 0.6 or l.get_minimum_size().y > l.size.y + 0.6:
			out.append("%d: %s of %s" % [i, r, on.size])
		if l is Label and l.get_visible_line_count() < l.get_line_count():
			out.append("%d: \"%s\" is cut" % [i, l.text.left(20)])
		for o: Array in rects:
			var both: Rect2 = o[0].intersection(r) if o[1] == on_sheet else Rect2()
			if both.size.x > 2.0 and both.size.y > 2.5:
				out.append("%d: %s lies over %s" % [i, r, o[0]])
		rects.append([r, on_sheet])
	return out


# ---------------------------------------------------------------- in the game

func _buttons(under: Node, text: String) -> Array:
	return under.find_children("*", "Button", true, false).filter(func(b): return b.text == text)


func _menu() -> void:
	root.size = Vector2i(1920, 1080)
	main.set_ui_scale(1.0)
	await frames(2)
	main.menus.open("main")
	var page = main.menu_pages["info"]
	check(main.menus.press("Information") and main.menus.at("info"), "the main menu has a page for it")
	check(main.menus.button("Lore") != null and main.menus.button("Tutorials") != null and main.menus.button("Map") != null and main.menus.button("News") != null, "...with a door to the Lore, beside the Tutorials, the Map and the News")
	main.menus.press("Lore")
	await frames(2)
	var s = page.book
	check(s != null and s.get_script() == load("res://scripts/lore_screen.gd") and main.menus.at("lore") and main._any_panel_open(), "it opens the book")
	s.go(0)
	var seen := [s.at]
	var steps := 0
	while s.at < s.pages() - 1 and steps < 40:
		steps += 1
		await press(KEY_RIGHT)
		if not s.at in seen:
			seen.append(s.at)
	await press(KEY_RIGHT)
	check(seen == range(s.pages()) and s.at == s.pages() - 1, "the arrow keys go through all %d pages and stop at the last" % seen.size())
	await create_timer(0.6).timeout
	check(s._book.get_child_count() == 2 and s._left.scale.x == 1.0 and s._right.scale.x == 1.0, "every turned page is gone, two lie flat")
	await press(KEY_LEFT)
	await press(KEY_LEFT)
	check(s.at == s.pages() - 3, "and back")
	await press(KEY_HOME)
	check(s.at == 0, "Home: the first")
	await press(KEY_LEFT)
	check(s.at == 0, "nothing before it")
	main.menus.press(Story.CHAPTERS[5]["title"])
	check(s.at == 5 and main.menus._page.find_child("Chapter5", true, false).chosen and not main.menus._page.find_child("Chapter0", true, false).chosen, "a button of the list opens its chapter, and wears the horns")
	_click(s._right)
	check(s.at == 6, "a click on the right page turns on")
	_click(s._left)
	check(s.at == 5, "on the left page, back")
	_buttons(s._right, "Next  >")[0].pressed.emit()
	check(s.at == 6, "so do the buttons at the foot")
	await press(KEY_G)
	check(page.book == s and s.at == 6 and not main.chat_edit.visible, "other keys do nothing")
	await press(KEY_ESCAPE)
	await frames(1)
	check(page.book == null and not is_instance_valid(s) and main.menus.visible and main.menus.at("info"), "Esc: back at the page it was opened from")
	main.menus.press("Lore")
	await frames(1)
	check(page.book.at == 6, "it opens where it was left")
	# A small screen and big letters: what is longer than the page comes down line by line, and only then does it turn.
	root.size = Vector2i(1280, 720)
	main.set_ui_scale(1.5)
	await frames(3)
	s = page.book
	check(s.at == 6, "another size of text: still at that chapter")
	var steps_down := 0
	for i in s.pages():
		s.go(i)
		s._settle()
		await frames(2)
		if s._right.has_meta("scroll") and s._right.get_meta("scroll").get_v_scroll_bar().max_value > s._right.get_meta("scroll").size.y + 4.0:
			break
	var there: int = s.at
	var sheet: ScrollContainer = s._right.get_meta("scroll")
	while s.at == there and steps_down < 30:
		steps_down += 1
		await press(KEY_SPACE)
		if s.at == there and not is_instance_valid(sheet):
			break
	check(steps_down > 1 and s.at == there + 1, "Space reads on down a long page, and turns at its end (%d times)" % steps_down)
	root.size = Vector2i(1920, 1080)
	main.set_ui_scale(1.0)
	await frames(2)
	main.start_practice()
	await frames(3)
	check(page.book == null and main.menus.base == "" and main.mode == "practice", "a round begins: it is gone")


func _click(on: Control) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	on.gui_input.emit(e)
