# The Lore book (Ted, Dec 25): every chapter has its words, notes and picture and fits its pages at every size of screen, it
# opens from the main menu, turns by keys, mouse and list, and is gone on Esc, on Back and as a round begins.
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

# Everything with words in it lies inside its page or list row, none over another.
func _fits(want: Array) -> void:
	var size := Vector2(want[0], want[1])
	var vp := SubViewport.new()
	vp.disable_3d = true
	vp.size = Vector2i(size)
	vp.size_2d_override = Vector2i(size / float(want[2]))
	vp.size_2d_override_stretch = true
	root.add_child(vp)
	var s = load("res://scripts/lore_screen.gd").open(vp, Story.CHAPTERS[0]["id"])
	await frames(2)
	var wrong := []
	var small := 99.0
	for i in s.pages():
		s.go(i)
		s._settle()
		await frames(1)
		for page in [s._left, s._right]:
			wrong.append_array(_check_page(page, i))
		small = minf(small, s.letters_used.get(i, 99.0))
	for r in s._rows:
		var says: Label = r.get_meta("says")
		if says.position.y < -0.5 or says.position.y + says.size.y > r.size.y + 0.5 or says.position.x + says.get_minimum_size().x > r.size.x + 0.5:
			wrong.append("list: %s %s in %s" % [says.text, says.get_rect(), r.size])
	for c: Control in s._all.get_children():
		if not Rect2(Vector2(-1, -1), s.size + Vector2(2, 2)).encloses(c.get_rect()):
			wrong.append("off the screen: %s" % c.get_rect())
	check(wrong.is_empty() and s.over.is_empty(), "%dx%d at %.0f %%: all %d pages fit, letters from %.1f (wrong: %s %s)" % [want[0], want[1], want[2] * 100, s.pages(), small, wrong, s.over])
	s.close()
	await frames(2)
	vp.queue_free()


func _check_page(page: Control, i: int) -> Array:
	var out := []
	var rects := []
	for l: Control in page.find_children("*", "Control", true, false):
		if not (l is Label or l is Button or l is Art) or l.is_queued_for_deletion():
			continue
		var r := Rect2(l.global_position - page.global_position, l.size)
		if not Rect2(Vector2.ZERO, page.size).grow(0.6).encloses(r) or l.get_minimum_size().x > l.size.x + 0.6 or l.get_minimum_size().y > l.size.y + 0.6:
			out.append("%d: %s of %s" % [i, r, page.size])
		if l is Label and l.get_visible_line_count() < l.get_line_count():
			out.append("%d: \"%s\" is cut" % [i, l.text.left(20)])
		for o: Rect2 in rects:
			var both := o.intersection(r)
			if both.size.x > 2.0 and both.size.y > 2.5:
				out.append("%d: %s lies over %s" % [i, r, o])
		rects.append(r)
	return out


# ---------------------------------------------------------------- in the game

func _buttons(under: Node, text: String) -> Array:
	return under.find_children("*", "Button", true, false).filter(func(b): return b.text == text)


func _menu() -> void:
	check(main.menus.press("Information") and main.menus.at("info"), "the main menu has a page for it")
	check(main.menus.button("Lore") != null and main.menus.button("Tutorials") != null and main.menus.button("Map") != null, "...with a door to the Lore, beside the Tutorials and the Map")
	main.menus.press("Lore")
	await frames(2)
	var s = main.tutorial
	check(s != null and s.get_script() == load("res://scripts/lore_screen.gd") and main._any_panel_open(), "it opens the book")
	s.go(0)
	var seen := [s.at]
	for i in s.pages() + 3:
		await press(KEY_RIGHT)
		if not s.at in seen:
			seen.append(s.at)
	check(seen == range(s.pages()) and s.at == s.pages() - 1, "the arrow keys go through all %d pages and stop at the last" % seen.size())
	await create_timer(0.6).timeout
	check(s._book.get_child_count() == 2 and s._left.scale.x == 1.0 and s._right.scale.x == 1.0, "every turned page is gone, two lie flat")
	await press(KEY_LEFT)
	await press(KEY_PAGEUP)
	check(s.at == s.pages() - 3, "and back")
	await press(KEY_HOME)
	check(s.at == 0, "Home: the first")
	await press(KEY_LEFT)
	check(s.at == 0, "nothing before it")
	s._rows[5].pressed.emit()
	check(s.at == 5, "a row of the list opens its chapter")
	_click(s._right)
	check(s.at == 6, "a click on the right page turns on")
	_click(s._left)
	check(s.at == 5, "on the left page, back")
	_buttons(s._right, "Next  >")[0].pressed.emit()
	check(s.at == 6, "so do the buttons at the foot")
	await press(KEY_G)
	check(main.tutorial == s and s.at == 6 and not main.chat_edit.visible, "other keys do nothing")
	await press(KEY_ESCAPE)
	await frames(1)
	check(main.tutorial == null and not is_instance_valid(s) and main.menus.visible and main.menus.at("info"), "Esc: back at the page it was opened from")
	main.open_lore()
	await frames(1)
	check(main.tutorial.at == 6, "it opens where it was left")
	_buttons(main.tutorial, "Back")[0].pressed.emit()
	await frames(2)
	check(main.tutorial == null, "Back closes it too")
	main.open_lore()
	main.open_tutorial()
	await frames(1)
	check(main.tutorial.get_script() == load("res://scripts/lore_screen.gd"), "the Tutorial doesn't open on top of it")
	main.start_practice()
	await frames(3)
	check(main.tutorial == null and main.mode == "practice", "a round begins: it is gone")


func _click(on: Control) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	on.gui_input.emit(e)
