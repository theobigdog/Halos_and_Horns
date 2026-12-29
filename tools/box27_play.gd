# Plays Box 27 from start to finish in the real game, hidden and silent, with nothing but mouse and keys: the main menu, Information, the map, the
# Truce Hall, six questions (one answered wrong first), away and back in the middle, the one stamp, the voucher, and then the other stamp.
#   powershell -File tools\render_hidden.ps1 --resolution 1920x1080 -s res://tools/box27_play.gd '--' '--size=1920x1080' '--out=C:/x/b'
# Pictures on the way (C:/x/b_01_menu.png ...), the longest frames of each part, and a line WRONG for whatever isn't as it should be.
#   --end: only the stamps, the endings and the voucher
# It takes nearly 5 minutes. The box's saved place is the tools' own, and the voucher is only given in memory.
extends SceneTree

const Screen = preload("res://scripts/box27_screen.gd")
const Words = Screen.Words
const Progress = preload("res://scripts/progress.gd")
const CLERK := "Pip"

var main: Node
var m                            # main.menus
var way_in                       # menu_box27.gd
var s: Control
var _out := "tools/previews/box27play"
var _n := 0
var _last := 0
var _frames: Array = []
var _bad := 0
var _began := 0


func _initialize() -> void:
	_go.call_deferred()


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	if _last > 0:
		_frames.append((now - _last) / 1000.0)
		if now - _last > 100000 and s != null and is_instance_valid(s) and s.ending != null:
			print("   %d ms: %s, %d pictures, the shelf %s, box %d, %.1f s into it" % [(now - _last) / 1000, s.ending.kind, s.ending._pics.get_child_count(), s.ending.on_shelf, s.ending._days, (now - _began) / 1e6])
	_last = now
	return false


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.trim_prefix("--" + name + "=")
	return def


func ok(good: bool, what: String) -> void:
	if not good:
		_bad += 1
		print("WRONG  %s" % what)


func until(ready: Callable, what: String, secs := 20.0) -> void:
	var end := Time.get_ticks_msec() + secs * 1000.0
	while not ready.call():
		if Time.get_ticks_msec() > end:
			ok(false, "waited in vain: " + what)
			return
		await process_frame


func snap(what: String) -> void:
	_n += 1
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s_%02d_%s.png" % [_out, _n, what])
	_last = 0


# The longest frames since the last time.
func part(what: String) -> void:
	var f := _frames.duplicate()
	f.sort()
	if not f.is_empty():
		print("%s: %d frames, middle %.1f ms, longest %s" % [what, f.size(), f[f.size() / 2], f.slice(-3).map(func(v): return roundi(v))])
	_frames.clear()
	_last = 0


# ---------------------------------------------------------------- the mouse and the keys (in dots of the window)

func move(p: Vector2, held := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.button_mask = held
	root.push_input(e)


func button(p: Vector2, which: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down
	e.position = p
	e.global_position = p
	root.push_input(e)


func click(p: Vector2, which := MOUSE_BUTTON_LEFT) -> void:
	move(p)
	await process_frame
	button(p, which, true)
	await process_frame
	button(p, which, false)
	await process_frame


func key(k: Key, letter := 0) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.unicode = letter if down else 0
		e.pressed = down
		root.push_input(e)
	await process_frame


func of(c: CanvasItem, p: Vector2) -> Vector2:
	return root.get_final_transform() * c.get_global_transform_with_canvas() * p


func mid(c: Control) -> Vector2:
	return of(c, c.size * 0.5)


# ---------------------------------------------------------------- the desk

func still() -> void:
	await until(func(): return not s.busy and s._form_at == 0.0 and s.sheets.values().all(func(it): return not it.going() and not (it._turning != null and it._turning.is_running())), "the desk is still")


func form(id: String) -> Vector2:
	for h in s.hots:
		if h["id"] == id:
			return of(s, (h["r"].get_center() + s._form_corner()) * s.k)
	ok(false, "no %s on the form" % id)
	return Vector2.ZERO


func ended(id: String) -> Vector2:
	for h in s.ending.hots:
		if h["id"] == id:
			return of(s.ending, h["r"].get_center() * s.ending.k)
	ok(false, "no button %s under the shelf" % id)
	return Vector2.ZERO


func paper(id: String) -> Vector2:
	var it: Node2D = s.sheets[id]
	for y in 21:
		for x in 21:
			var d := Vector2((x * 8 + 10) % 21 - 10, (y * 8 + 10) % 21 - 10) / 22.0
			var p: Vector2 = it.to_global(Vector2(it.w, it.h()) * d) / s.k
			if s.sheet_at(p) == it and s.what_at(p) == "sheet":
				return of(s, p * s.k)
	ok(false, "%s can't be reached" % id)
	return Vector2.ZERO


func fill(answers: Array) -> void:
	for j in answers.size():
		await click(form("blank%d" % j))
		var line: Array = s.menu.filter(func(m): return str(m["v"]) == str(answers[j]))
		ok(line.size() == 1, "the list has %s" % str(answers[j]))
		if line.size() == 1:
			await click(of(s, (s._pick_r.position + line[0]["r"].get_center()) * s.k))
	ok(s.picks.map(func(p): return str(p)) == answers.map(func(p): return str(p)), "the form has the answers %s" % [answers])


# A button of the page (or of the window on top), by its words.
func press(words: String) -> void:
	var b: BaseButton = m.button(words)
	ok(b != null and b.is_visible_in_tree() and not b.disabled, "there is a button \"%s\"" % words)
	if b != null:
		await click(mid(b))


# From the map into the box, the way a player gets there.
func into_the_box(word: String, took := "") -> void:
	await until(func(): return m.at("realm") and main.menu_pages["realm"].its().stage != null, "the map")
	var map: Control = main.menu_pages["realm"].its().stage
	await until(func(): return map._risen >= 1.0 and not map.flying(), "the map's pictures")
	await create_timer(0.6).timeout
	await snap("map" + took)
	var o: PackedVector2Array = map._doc["hall"]["outline"][0]
	var at := Vector2.ZERO
	for p in o:
		at += p / o.size()
	at = of(map, map._on_screen("hall", at.x, at.y))
	await click(at)
	part("the map")
	ok(m.windows.size() == 1, "a click on the hall opens its card")
	await create_timer(1.0).timeout
	await snap("card" + took)
	part("the card")
	await press(word)
	await until(func(): return way_in.box != null, "the box")
	s = way_in.box
	await create_timer(1.2).timeout


# ---------------------------------------------------------------- all of it

func _go() -> void:
	_out = _arg("out", _out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(_out).get_base_dir() if _out.is_relative_path() else _out.get_base_dir())
	var size := _arg("size", "1920x1080")
	root.size = Vector2i(int(size.get_slice("x", 0)), int(size.get_slice("x", 1)))
	Screen.SafeFile.forget(Screen.save_path())
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await until(func(): return main.booted, "the game", 120.0)
	main._offer_due = false
	m = main.menus
	way_in = main.menu_pages["box27"]
	await create_timer(2.0).timeout
	m._shut_all()   # (the first start asks things of its own)
	Progress.reset_memory()
	ok(m.at("main"), "the main menu")
	await snap("menu")
	part("getting there")
	var end := "--end" in OS.get_cmdline_user_args()
	if end:
		Screen.SafeFile.write(Screen.save_path(), JSON.stringify({"step": 6, "hints": 0, "picks": [], "said": [], "sig": ""}).to_utf8_buffer(), Screen._whole, 0.0)
	await press("Information")
	await until(func(): return m.at("info"), "Information")
	await create_timer(0.5).timeout
	await snap("information")
	part("Information")
	await press("Map")
	await into_the_box("Carry on" if end else "Open Box 27")
	part("the box, shut")
	await snap("shut")
	await click(of(s, Vector2(s.W, s.H) * 0.5 * s.k))
	await still()
	ok(s.step == (6 if end else 0) and s.sheets["final" if end else "memo"].big, "the box is open, the letter lies there open")
	await snap("open")
	await key(KEY_ESCAPE)
	await still()
	for step in 0 if end else 6:
		await _look_round(step)
		var blanks: Array = Words.FORM[step]["blanks"]
		var right := blanks.map(func(b): return b["right"])
		if step == 1:
			var other = Words.WHO.keys().filter(func(v): return v != right[0])[0] if blanks[0]["list"] is String else (int(right[0]) + 1) % blanks[0]["list"].size()
			await fill([other] + right.slice(1))
			await click(form("hand"))
			await create_timer(0.4).timeout
			ok(s.step == 1 and not s.said.is_empty(), "a wrong answer is told, and stays")
			await click(form("ask"))
			ok(s.hints == 1, "Marjoram gives a hint")
			await snap("wrong")
		await fill(right)
		await click(form("hand"))
		await still()
		ok(s.step == step + 1, "answer %d is right" % (step + 1))
		await create_timer(0.3).timeout
		await snap("letters_%d" % (step + 1))
		part("question %d" % (step + 1))
		while s.any_open():
			await key(KEY_ESCAPE)
			await still()
		if step == 2:
			await click(form("leave"))
			await into_the_box("Carry on", "_again")
			await click(of(s, Vector2(s.W, s.H) * 0.5 * s.k))
			await still()
			ok(s.step == 3, "it kept the place")
			while s.any_open():
				await key(KEY_ESCAPE)
				await still()
			part("away and back")
	await click(of(s._name, s._name.size * 0.5))
	for c in CLERK:
		await key(OS.find_keycode_from_string(c.to_upper()), c.unicode_at(0))
	ok(s._name.text == CLERK, "the clerk's name is on the form (%s)" % s._name.text)
	await snap("signed")
	ok(Progress.choices_left() == 0, "no voucher before the stamp")
	await _stamp("unsolved", 9.0)
	ok(Progress.choices_left() == 1, "the first stamp earns the voucher")
	await _spend()
	await click(ended("again"))
	await until(func(): return s.ending == null, "back at the desk")
	await still()
	ok(s.step == 6 and s._name.text == CLERK, "the ink is out, the name stays")
	await _stamp("solved", 14.0)
	ok(Progress.choices_left() == 0 and Progress.data()["choices"].size() == 1, "no second voucher")
	await click(ended("leave"))
	await until(func(): return m.at("realm") and way_in.box == null, "back on the map")
	await create_timer(1.5).timeout
	ok("Box 27, stamped" in m.words(), "the map says stamped")
	await snap("stamped")
	await key(KEY_ESCAPE)
	ok(m.at("info"), "Escape: Information")
	await key(KEY_ESCAPE)
	await create_timer(0.5).timeout
	ok(m.at("main") and m.windows.is_empty() and main.mode == "menu" and not main.title_screen._held and not main.music.silent and not main.music.hushed, "back in the main menu, with its music")
	Screen.SafeFile.forget(Screen.save_path())
	print("%s: %d pictures, %d wrong" % [size, _n, _bad])
	OS.kill(OS.get_process_id())


# What a player does with the papers: read one, turn one, make one bigger, drag one, two open at once.
func _look_round(step: int) -> void:
	var ids: Array = s.sheets.keys().filter(func(id): return not str(id).begins_with("note"))
	var id: String = ids[-1]
	await click(paper(id))
	await still()
	ok(s.sheets[id].big, "%s opens" % id)
	var p := paper(id)
	button(p, MOUSE_BUTTON_WHEEL_UP, true)
	button(p, MOUSE_BUTTON_WHEEL_UP, false)
	await still()
	await click(paper(id), MOUSE_BUTTON_RIGHT)
	await still()
	if step in [0, 3]:
		await click(paper(ids[1] if ids[1] != id else ids[2]))
		await still()
		await snap("reading_%d" % (step + 1))
	while s.any_open():
		await key(KEY_ESCAPE)
		await still()
	p = paper(id)
	var to: Vector2 = p + Vector2(60, -40) * s.k
	move(p)
	button(p, MOUSE_BUTTON_LEFT, true)
	for i in 8:
		move(p.lerp(to, (i + 1) / 8.0), MOUSE_BUTTON_MASK_LEFT)
		await process_frame
	button(to, MOUSE_BUTTON_LEFT, false)
	await still()
	ok(not s.sheets[id].big and s.sheets[id].own, "%s is dragged" % id)


func _stamp(kind: String, look: float) -> void:
	await click(form(kind))
	await until(func(): return s.ending != null, "the ending")
	_began = Time.get_ticks_usec()
	part("the stamp")
	await create_timer(look).timeout
	await snap(kind)
	ok(main.music.silent == (kind == "solved"), "%s: the music" % kind)
	await until(func(): return s.ending._buttons >= 1.0, "the shelf", 120.0)
	ok(s.ending.rung == (12 if kind == "solved" else 0), "%s: %d strokes of the bell" % [kind, s.ending.rung])
	await snap(kind + "_shelf")
	part(kind)


func _spend() -> void:
	await click(ended("reward"))
	ok(m.windows.size() == 1 and m.windows[-1]["title"] == "Special Voucher", "the voucher's window")
	await create_timer(1.5).timeout
	await snap("voucher")
	var panel: Control = m.windows[-1]["node"]
	var cards := panel.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("id") and b.is_visible_in_tree())
	var id := str(cards[2].get_meta("id"))
	await click(mid(cards[2]))
	await create_timer(0.4).timeout
	await snap("voucher_picked")
	await click(mid(panel.find_child("Keep", true, false)))
	await create_timer(0.6).timeout
	ok(Progress.choices_left() == 0 and id in Progress.data()["owned"], "a piece is picked, the voucher is spent")
	await snap("voucher_spent")
	await key(KEY_ESCAPE)
	ok(m.windows.is_empty() and way_in.box == s, "Escape shuts only that window")
	ok(s.ending.hots.all(func(h): return h["id"] != "reward"), "its button under the shelf is gone")
	part("the voucher")
