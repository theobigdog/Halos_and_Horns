# Box 27, the little detective game with papers on a desk (box27_screen.gd): its words fit their papers at every size of window, each
# question has one right answer, hints, stamps, endings, the voucher, the saved place, and the desk under real mouse and key events.
# (It gives the story away. Papers and lists are measured, not looked at: tools/box27_view.gd takes the pictures.)
#   godot --headless -s res://tests/test_box27.gd                 -- --only=words,fits,asks,ends,place,hands,wild,game   only these parts
extends SceneTree

const Screen = preload("res://scripts/box27_screen.gd")
const Ending = preload("res://scripts/box27_ending.gd")
const Words = preload("res://scripts/box27_words.gd")
const Page = preload("res://scripts/box27_page.gd")
const Progress = preload("res://scripts/progress.gd")
const SafeFile = preload("res://scripts/safe_file.gd")
const FILES := ["words", "page", "sheet", "screen", "ending", "light"]
const SIZES := [Vector2i(1920, 1080), Vector2i(3440, 1440), Vector2i(1280, 720), Vector2i(1000, 700)]
const PARTS := ["words", "fits", "asks", "ends", "place", "hands", "wild", "game"]
const FIRST := 14                              # what lies there to begin with: eight faces, six papers
const QUIET_MS := 90000                        # nothing checked for so long: something hangs

var failures := 0
var s: Control                                 # the open box
var on: Node                                   # what it is opened on, and the viewport that is in
var vp: Viewport
var told := []                                 # "closed", "to_map", as they came
var errors := Errors.new()
var _beat := 0
var _done := false
var _kept := []


# A script error ends only the function it is in, so it may show no other way.
class Errors extends Logger:
	var seen := []
	var lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool,
			error_type: int, _traces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		lock.lock()
		seen.append("%s:%d %s: %s %s" % [file, line, function, code, rationale])
		lock.unlock()

	func take(of := "") -> Array:
		lock.lock()
		var out := seen.filter(func(e): return (of == "" or of in e) and not "Parse JSON failed" in e)   # (that one: a spoiled file, on purpose)
		seen = []
		lock.unlock()
		return out


func _initialize() -> void:
	seed(20261228)
	OS.low_processor_usage_mode_sleep_usec = 500      # (with nothing to draw on every picture waits 7 ms: too long for all there is to look at)
	OS.add_logger(errors)
	_beat = Time.get_ticks_msec()
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if not _done and Time.get_ticks_msec() - _beat > QUIET_MS:
		check(false, "it goes on (nothing for %d s; errors: %s)" % [QUIET_MS / 1000, errors.take()])
		_finish()
	return false


func check(cond: bool, what: String) -> void:
	_beat = Time.get_ticks_msec()
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _finish() -> void:
	_done = true
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


func frames(n: int) -> void:
	for i in n:
		await process_frame


# Waits for something, but not forever.
func until(ready: Callable, secs := 12.0) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while not ready.call():
		if Time.get_ticks_msec() > end:
			return false
		await process_frame
	return true


func _run() -> void:
	var only := PARTS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	root.size = SIZES[0]
	var layer := CanvasLayer.new()
	root.add_child(layer)
	for dir in [Page.FONTS, Page.PICTURES]:    # (the box lets go of these each time it is put away; here it is opened a hundred times)
		for file in ResourceLoader.list_directory(dir):
			if dir == Page.PICTURES or Page.HANDS.values().any(func(h): return h[0] == file):
				_kept.append(load(dir + file))
	for part in PARTS:
		if part in only:
			on = layer
			vp = root
			var began := Time.get_ticks_msec()
			await call("_" + part)
			if is_instance_valid(s):
				s.queue_free()
			await frames(2)
			var wrong := errors.take("box27" if part == "game" else "")
			check(wrong.is_empty(), "%s: no errors (%d: %s)" % [part, wrong.size(), wrong.slice(0, 6)])
			print("      (%s: %.1f s)" % [part, (Time.get_ticks_msec() - began) / 1000.0])
	SafeFile.forget(Screen.save_path())
	_finish()


# ---------------------------------------------------------------- opening it

func _write(d) -> void:
	SafeFile.forget(Screen.save_path())
	var f := FileAccess.open(Screen.save_path(), FileAccess.WRITE)
	if d is PackedByteArray:
		f.store_buffer(d)
	else:
		f.store_string(d if d is String else JSON.stringify(d))
	f.close()


# The box on the desk, still shut, with whatever place is saved.
func _shut(hurry := 60.0) -> void:
	if is_instance_valid(s) and not s.is_queued_for_deletion():
		s.queue_free()
		await process_frame
	told = []
	s = Screen.open(on)
	s.hurry = hurry
	s.closed.connect(func(): told.append("closed"))
	s.to_map.connect(func(): told.append("to_map"))
	await process_frame


# Everything has stopped moving.
func _still() -> bool:
	return await until(func(): return not s.busy and (s._form_at == 0.0 or s.step < 0) and s.sheets.values().all(func(it): return not it.going() and not _turns(it)))


func _turns(it: Node2D) -> bool:
	return it._turning != null and it._turning.is_running()


func _opened() -> void:
	await _shut()
	await s.open_box()
	await _still()


# The desk after `step` answers, with nothing open.
func _at(step: int, extra := {}) -> void:
	if step == 0 and extra.is_empty():
		SafeFile.forget(Screen.save_path())
	else:
		_write({"step": step, "hints": 0, "picks": [], "said": [], "sig": ""}.merged(extra, true))
	await _opened()
	s.drop_all()
	await _still()


# ---------------------------------------------------------------- mouse and keys, as the game gets them (places in desk units)

func _move(p: Vector2, buttons := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p * s.k
	e.global_position = e.position
	e.button_mask = buttons
	vp.push_input(e)


func _button(p: Vector2, which: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down
	e.position = p * s.k
	e.global_position = e.position
	vp.push_input(e)


func _click(p: Vector2, which := MOUSE_BUTTON_LEFT) -> void:
	_move(p)
	_button(p, which, true)
	if is_instance_valid(s):
		_button(p, which, false)
	await process_frame


func _drag(from: Vector2, to: Vector2) -> void:
	_move(from)
	_button(from, MOUSE_BUTTON_LEFT, true)
	for i in range(1, 6):
		_move(from.lerp(to, i / 5.0), MOUSE_BUTTON_MASK_LEFT)
		await process_frame
	_button(to, MOUSE_BUTTON_LEFT, false)
	await process_frame


func _key(key: Key, letter := 0) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.unicode = letter if down else 0
		e.pressed = down
		vp.push_input(e)
	await process_frame


func _type(text: String) -> void:
	for c in text:
		await _key(OS.find_keycode_from_string("Space" if c == " " else c.to_upper()), c.unicode_at(0))


# Where a paper can be clicked (INF: nowhere, all of it lies under others).
func _spot(it: Node2D) -> Vector2:
	var best := Vector2.INF
	var near := INF
	for y in 25:
		for x in 25:
			var d := Vector2(x - 12, y - 12) / 26.0
			if d.length() < near:
				var p: Vector2 = it.to_global(Vector2(it.w, it.h()) * d) / s.k
				if s.sheet_at(p) == it and s.what_at(p) == "sheet":
					best = p
					near = d.length()
	return best


# The middle of a button or blank on the form.
func _on_form(id: String) -> Vector2:
	for h in s.hots:
		if h["id"] == id:
			return h["r"].get_center() + s._form_corner()
	return Vector2.INF


func _on_end(id: String) -> Vector2:
	for h in s.ending.hots:
		if h["id"] == id:
			return h["r"].get_center()
	return Vector2.INF


# ---------------------------------------------------------------- the words

func _words() -> void:
	# every letter each hand has to write: by hand, and "slant" for the one hand that has a font of its own for that
	var asked := {}
	for p in Words.PAPERS:
		_letters(p["f"], "plain", false, asked)
		_letters(p.get("b", ""), "plain", false, asked)
	for l in Words.LETTERS.values():
		_letters(l["f"], "plain", false, asked)
	for who in Words.WHO.values():
		_letters([who["name"], who["back"]], "mj", false, asked)
		_letters(["the " + who["name"], who["name"]], "guardian", false, asked)      # (filled in on the form)
		_letters(["the " + who["name"], who["name"]], "plain", false, asked)         # (in the list)
	for f in Words.FORM:
		_letters(f["name"].to_upper(), "rock", false, asked)
		_letters([f["text"], f["hints"].size()], "plain", false, asked)
		_letters(f["hints"], "mj", false, asked)
		for b in f["blanks"]:
			_letters(b["ask"], "plain", false, asked)
			if b["list"] is Array:
				for hand in ["plain", "guardian", "soot"]:
					_letters(b["list"], hand, false, asked)
	_letters(Words.CLERKS, "guardian", false, asked)
	_letters([Words.COUNT, Words.DAYS.map(func(d): return d[0])], "rock", false, asked)
	_letters([Words.TOLL.values(), Words.DAYS.map(func(d): return d[1]), Words.LAST.values()], "plain", false, asked)
	# what stands in the code itself: buttons, labels, Soot
	var quoted := RegEx.create_from_string("\"([^\"\\\\]*)\"")
	for file in ["screen", "ending"]:
		for m in quoted.search_all(FileAccess.get_file_as_string("res://scripts/box27_%s.gd" % file)):
			for hand in ["plain", "mj", "rock", "soot", "guardian"]:
				_letters(m.get_string(1), hand, false, asked)
	var missing := []
	var letters := 0
	for key in asked:
		var font := Page.font(key[0], false, key[1])
		for c in asked[key]:
			letters += 1
			if not font.has_char(c):
				missing.append("%s: %s" % [key[0], String.chr(c)])
	check(asked.size() >= Page.HANDS.size() and letters > 500, "the letters of %d hands were looked up (%d)" % [asked.size(), letters])
	check(missing.is_empty(), "every hand has all the letters it is asked for (missing: %s)" % [missing])
	check(asked.keys().all(func(key): return Page.HANDS.has(key[0])), "no words in a hand that isn't there")
	var memo := Page.lay(Words.PAPERS[0]["f"], Words.PAPERS[0]["w"])
	var short := memo.merged({"h": memo["h"] - 45.0}, true)
	var narrow := memo.merged({"w": memo["w"] - 60.0}, true)
	check(not _outside(short).is_empty() and not _outside(narrow).is_empty() and not Page.font("mj").has_char(0x6F22), "(words off a paper, or a letter that isn't there, would be noticed)")
	var british := RegEx.create_from_string("(?i)\\w*(colour|pyjama|metre|grey|favour|centre|neighbour)\\w*")
	var found := []
	for file in FILES:
		for m in british.search_all(FileAccess.get_file_as_string("res://scripts/box27_%s.gd" % file)):
			found.append(m.get_string())
	check(found.is_empty(), "American spelling (not: %s)" % [found])
	var no_picture := []
	for name in ["desk", "card", "hall", "bell", "cake", "hnight", "hsnowing", "hnoon", "hdawn"] + Words.WHO.keys().map(func(w): return "p_" + w):
		if Page.picture(name) == null or Page.picture(name).get_width() < 64:
			no_picture.append(name)
	check(no_picture.is_empty(), "every picture is there (not: %s)" % [no_picture])
	Page.forget()


func _letters(n, hand: String, slant: bool, asked: Dictionary) -> void:
	if n is String:
		var key := [hand, slant and hand == "plain"]
		if not asked.has(key):
			asked[key] = {}
		for c in n.replace("\u00a0", " ").replace("\n", ""):
			asked[key][c.unicode_at(0)] = 1
	elif n is Array:
		for c in n:
			_letters(c, hand, slant, asked)
	elif n is Dictionary and n.has("svg"):
		for d in n["svg"]:
			if d.has("t"):
				_letters(d["t"], d["hand"], false, asked)
	elif n is Dictionary and n.has("c"):
		_letters(n["c"], n.get("s", {}).get("hand", hand), n.get("s", {}).get("slant", 0) > 0 or slant, asked)


# ---------------------------------------------------------------- does it fit

# Every line of laid words as a rect: from its highest letters to its lowest. `u`: how many dots a unit had.
func _lines(f: Dictionary, at: Vector2, u: float) -> Array:
	var out := []
	for l in f["lines"]:
		var r := Rect2()
		for g in l["segs"]:
			var high: float = g["px"] / u
			var one := Rect2(at.x + g["x"], at.y + l["y"] - high * 0.75, g["end"] - g["x"], high)
			r = one if r.size == Vector2.ZERO else r.merge(one)
		if r.size != Vector2.ZERO:
			out.append(r)
	return out


# The words that stick out of a paper.
func _outside(laid: Dictionary) -> Array:
	var out := []
	var paper := Rect2(0, 0, laid["w"], laid["h"]).grow(0.5)
	for o in laid["ops"]:
		var rects := []
		if o.has("text"):
			rects = _lines(o["text"], o["at"], Page.U)
		elif o.has("svg"):
			var by := Vector2(o["r"].size.x / o["view"][2], o["r"].size.y / o["view"][3])
			for d in o["svg"]:
				if d.has("t"):
					var st := Page.style({"hand": d["hand"], "px": d["px"]})
					var high := Page.dots(st, 4.0) / 4.0
					var wide := Page.font(d["hand"]).get_string_size(d["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, Page.dots(st, 4.0)).x / 4.0
					rects.append(Rect2(o["r"].position + (Vector2(d["at"][0], d["at"][1] - high * 0.75) - Vector2(o["view"][0], o["view"][1])) * by, Vector2(wide, high) * by))
		elif o.has("pic"):
			rects = [o["r"]]
		for r: Rect2 in rects:
			for p in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
				if o.has("turn"):
					p = (p - o["turn"][0]).rotated(o["turn"][1]) + o["turn"][0]
				if not paper.has_point(p):
					out.append("%s of %.0f x %.0f" % [r, laid["w"], laid["h"]])
					break
	return out


# A paper as it lies there (straight or crooked).
func _bounds(it: Node2D) -> Rect2:
	var r := Rect2(it.position, Vector2.ZERO)
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		r = r.expand(it.position + (Vector2(it.w, it.h()) * 0.5 * q * it.scale).rotated(it.rotation))
	return r


# What on the form is off its sheet, or runs into what stands at its foot.
func _form_wrong() -> Array:
	var out := []
	var sheet := Rect2(0, 0, s.FORM_W, s.H - 36.0)
	var foot := {}
	for h in s.hots:
		if h["id"] in ["again", "leave"]:
			foot[h["id"]] = h["r"]
	var how: Dictionary = s._form_ops[-1]
	var how_lines := _lines(how["text"], how["at"], s.k)
	var top := minf(how["at"].y, minf(foot["again"].position.y, foot["leave"].position.y))
	var body := []
	for o in s._form_ops.slice(0, -1):
		if o.has("text"):
			body.append_array(_lines(o["text"], o["at"], s.k))
		elif o.has("line"):
			body.append(o["line"])
		elif o.has("found"):
			body.append(Rect2(o["found"] - Vector2(28, 28), Vector2(56, 56)))
		elif o.has("cough"):
			body.append(Rect2(o["cough"], Vector2(o["wide"], 26)))
	var clicks := []
	for h in s.hots:
		if not foot.has(h["id"]):
			body.append(h["r"])
			clicks.append(h["r"])
		if h["kind"] == "blank":
			var w: float = Page.flow([h["text"]], Page.style(h["st"]), 9999.0, s.k)["w"]
			if w > h["r"].size.x:
				out.append("\"%s\" is wider than its blank" % h["text"])
	if s._name.visible:
		var r: Rect2 = s._name.get_meta("r")
		body.append(r)
		clicks.append(r)
		if s._name.size.y > (r.size.y + 4.0) * s.k or not Rect2(s._form.position, s._form.size).encloses(s._name.get_rect()):
			out.append("the name's line %s" % s._name.get_rect())
	for r: Rect2 in body:
		if r.position.x < 8.0 or r.end.x > sheet.end.x - 8.0 or r.position.y < 8.0:
			out.append("off the sheet: %s" % r)
		if r.end.y > top:
			out.append("%.0f too low: %s" % [r.end.y - top, r])
	for i in clicks.size():
		for j in i:
			if clicks[i].intersects(clicks[j]):
				out.append("%s lies over %s" % [clicks[i], clicks[j]])
	for r: Rect2 in how_lines + foot.values():
		if not sheet.grow(-8.0).encloses(r):
			out.append("at the foot, off the sheet: %s" % r)
	for r: Rect2 in how_lines:
		if r.intersects(foot["again"]) or r.intersects(foot["leave"]):
			out.append("the hint at the foot runs into a button: %s" % r)
	return out


func _keys(b: Dictionary) -> Array:
	return Words.WHO.keys() if b["list"] is String else range(b["list"].size())


func _longest(b: Dictionary) -> Variant:
	var all := _keys(b)
	var st := Page.style({"hand": "guardian", "bold": 1, "px": 18})
	all.sort_custom(func(x, y): return Page.flow([Screen.word(b, x)], st, 9999.0, s.k)["w"] > Page.flow([Screen.word(b, y)], st, 9999.0, s.k)["w"])
	return all[0]


func _fits() -> void:
	Engine.time_scale = 40.0                   # (a paper takes its time to turn, however much of a hurry the rest is in)
	for size: Vector2i in SIZES:
		var sub := SubViewport.new()
		sub.disable_3d = true
		sub.size = size
		root.add_child(sub)
		on = sub
		vp = sub
		await _at(6)
		await _fits_papers("%d x %d" % [size.x, size.y])
		await _fits_form("%d x %d" % [size.x, size.y])
		await _fits_end("%d x %d" % [size.x, size.y])
		await _fits_letters("%d x %d" % [size.x, size.y])
		s.queue_free()
		await process_frame
		sub.queue_free()
		if size == SIZES[-1]:                  # (and as wide as many a small screen is)
			var other := SubViewport.new()
			other.disable_3d = true
			other.size = Vector2i(1280, 800)
			root.add_child(other)
			on = other
			vp = other
			await _fits_letters("1280 x 800")
			s.queue_free()
			await process_frame
			other.queue_free()
	Engine.time_scale = 1.0


# An answer's two letters come out open: what is written on the first can be read beside the second.
func _fits_letters(size: String) -> void:
	var wrong := []
	for step in [0, 2, 5]:
		await _at(step)
		s.picks = Words.FORM[step]["blanks"].map(func(b): return b["right"])
		await s.hand_in()
		await _still()
		var a: Node2D = s.sheets["own%d" % (step + 1)]
		var b: Node2D = s.sheets["note%d" % (step + 1) if step < 5 else "final"]
		var over := _bounds(b)
		if not Rect2(0, 0, s.D + 7.0, s.H).encloses(over) or not Rect2(0, 0, s.D, s.H).encloses(_bounds(a)):
			wrong.append("%s or %s is off the desk" % [a.id, b.id])
		for o in a.faces[0]["ops"]:
			if o.has("text"):
				for r: Rect2 in _lines(o["text"], o["at"], Page.U):
					var there := Rect2(a.position + (r.position - Vector2(a.w, a.h()) * 0.5) * a.s, r.size * a.s)
					if there.intersects(over):
						wrong.append("%s, %.0f under %s" % [a.id, there.end.x - over.position.x, b.id])
		if minf(a.s, b.s) < 1.0:
			wrong.append("%s %.2f, %s %.2f" % [a.id, a.s, b.id, b.s])
	check(wrong.is_empty(), "%s: two letters at once, neither over the other's words (not: %s)" % [size, wrong])


func _fits_papers(size: String) -> void:
	var desk := Rect2(0, 0, s.D + 7.0, s.H)
	var out := []
	var off := []
	var under := []
	var small := []
	var sides := 0
	for it: Node2D in s.sheets.values():
		if not desk.encloses(_bounds(it)):
			off.append("%s %s" % [it.id, _bounds(it)])
		if _spot(it) == Vector2.INF:
			under.append(it.id)
	for it: Node2D in s.sheets.values():
		s.lift(it)
		await until(func(): return not it.going())
		for side in it.faces.size():
			if side > 0:
				s.turn(it)
				await until(func(): return not _turns(it))
			sides += 1
			for o in _outside(it.faces[it.side]):
				out.append("%s, side %d: %s" % [it.id, side, o])
			var want: float = minf(1.55 * 1.3, (s.H - 78.0) / it.h()) if it.id.begins_with("p_") else 1.2 if it.id == "final" else 1.3
			if it.s < want - 0.001 or it.scale.x < want - 0.001:
				small.append("%s, side %d: %.2f" % [it.id, side, it.s])
			var b := _bounds(it)
			if it.two_sided():
				b = b.merge(s.turn_button(it))
			if not desk.encloses(b):
				off.append("%s, open, side %d: %s of %s" % [it.id, side, b, desk.size])
		s.drop(it)
		await until(func(): return not it.going())
	check(s.sheets.size() == 8 + Words.PAPERS.size() + Words.LETTERS.size() and sides > s.sheets.size(), "%s: %d papers, %d sides" % [size, s.sheets.size(), sides])
	check(out.is_empty(), "%s: every line of words lies on its paper (not: %s)" % [size, out])
	check(small.is_empty(), "%s: every paper can be read as big as it was meant (not: %s)" % [size, small])
	check(off.is_empty(), "%s: open or put down, all of it lies on the desk (not: %s)" % [size, off])
	check(under.is_empty(), "%s: no paper lies altogether under others (not: %s)" % [size, under])


func _fits_form(size: String) -> void:
	var wrong := []
	var lists := []
	for step in 6:
		_ask(step)
		for part in _form_wrong():
			wrong.append("%d, empty: %s" % [step + 1, part])
		var blanks: Array = Words.FORM[step]["blanks"]
		for j in blanks.size():
			s.open_pick(j)
			await process_frame
			if not Rect2(8, 8, s.W - 16.0, s.H - 16.0).encloses(s._pick_r):
				lists.append("%d.%d: %s" % [step + 1, j, s._pick_r])
			for m in s.menu:
				var in_row: float = 14.0 + (49.0 if m["who"] != "" else 0.0) + m["text"]["w"]
				if in_row > m["r"].size.x or m["text"]["lines"].size() > 1 or m["r"].end.y > s._pick_r.size.y:
					lists.append("%d.%d: %s" % [step + 1, j, m["r"]])
			s.choose(_longest(blanks[j]))
		for part in _form_wrong():
			wrong.append("%d, filled in: %s" % [step + 1, part])
		for i in 4:
			s.hint()
			await process_frame
			for part in _form_wrong():
				wrong.append("%d, hint %d: %s" % [step + 1, i + 1, part])
	_ask(6)
	s._name.text = "W".repeat(22)
	for part in _form_wrong():
		wrong.append("stamps: %s" % part)
	check(s._name.visible and _on_form("solved") != Vector2.INF, "%s: at the end there are the name and two stamps" % size)
	check(wrong.is_empty(), "%s: the form stays on its sheet, whatever is filled in and told (not: %s)" % [size, wrong])
	check(lists.is_empty(), "%s: so do the lists (not: %s)" % [size, lists])


# The form at this question, whatever lies on the desk.
func _ask(step: int) -> void:
	s.step = step
	s.hints = 0
	s.said = []
	s.picks = []
	s._fix_picks()
	s._set_form()


# The shelf with all its buttons, and the last words.
func _fits_end(size: String) -> void:
	s.reward = func(): return true
	s.pick_reward = func(): pass
	var wrong := []
	for kind in ["solved", "unsolved"]:
		s.stamp(kind)
		await until(func(): return s.ending != null)
		var e = s.ending
		await frames(2)
		var room := Rect2(0, 0, s.W, s.H)
		if e.hots.size() != 1 or not room.encloses(e.hots[0]["r"]):
			wrong.append("skip: %s" % [e.hots])
		for text in Words.TOLL.values() + Words.DAYS.map(func(d): return d[1]):
			if Page.flow([text], Page.style({"px": 36, "lh": 50}), s.W * 0.84, s.k)["lines"].size() > 2:
				wrong.append(text)
		e.escape()
		await until(func(): return e._buttons >= 1.0)
		var y := 868.0
		for text in Words.LAST[kind]:
			var f := Page.flow([text], Page.style({"px": 27, "lh": 38}), 9999.0, s.k)
			y += 38.0
			if f["w"] > s.W - 20.0:
				wrong.append("%s: %.0f wide" % [text, f["w"]])
		for i in e.hots.size():
			var r: Rect2 = e.hots[i]["r"]
			if not room.grow(-10.0).encloses(r) or r.position.y < y:
				wrong.append("%s: %s" % [e.hots[i]["id"], r])
			for j in i:
				if r.grow(4.0).intersects(e.hots[j]["r"]):
					wrong.append("%s over %s" % [e.hots[i]["id"], e.hots[j]["id"]])
		check(e.hots.size() == 4, "%s, %s: four buttons under the shelf" % [size, kind])
		s._again()
		await _still()
		s.drop_all()
		await _still()
	check(wrong.is_empty(), "%s: the shelf and its words fit too (not: %s)" % [size, wrong])


# ---------------------------------------------------------------- the six questions

func _all_ways(blanks: Array) -> Array:
	var out := [[]]
	for b in blanks:
		var more := []
		for have in out:
			for v in _keys(b):
				more.append(have + [v])
		out = more
	return out


# (as it comes back from a file: every number with a point)
func _plain(v) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(v)))


func _asks() -> void:
	await _at(0)
	var first: Array = Words.PAPERS.filter(func(p): return p["step"] == 0).map(func(p): return p["id"])
	check(s.sheets.size() == FIRST and first.size() == FIRST - 8 and first.all(func(id): return s.sheets.has(id)), "to begin with: eight faces and %d papers" % first.size())
	for step in 6:
		var f: Dictionary = Words.FORM[step]
		var blanks: Array = f["blanks"]
		var right := blanks.map(func(b): return b["right"])
		# the hints
		var heard := []
		var buttons := []
		for i in 4:
			buttons.append(s.hots.filter(func(h): return h["id"] == "ask")[0]["text"])
			await _click(_on_form("ask"))
			heard.append(s.said)
		check(f["hints"].size() == 3 and heard.slice(0, 3) == f["hints"], "%s: three hints from Marjoram" % f["name"])
		check(buttons == ["Ask Marjoram", "Ask again", "Ask again", "Just tell me"], "...asked for with %s" % [buttons])
		var soot := str(heard[3])
		check(heard[3][0]["s"]["hand"] == "soot" and blanks.all(func(b): return Screen.word(b, b["right"]) in soot), "...then Soot tells")
		await _click(_on_form("ask"))
		check(s.hints == 4 and s.said == heard[3] and s.what_at(_on_form("ask")) == "form", "...and that was all")
		# every answer there is
		var ways := _all_ways(blanks)
		check(ways.count(right) == 1 and blanks.all(func(b): return b["list"] is String or b["list"].all(func(t): return b["list"].count(t) == 1)), "one right answer among %d" % ways.size())
		var bad := []
		for i in ways.size():
			var way: Array = ways[i]
			if way == right:
				continue
			s.picks = way.duplicate()
			s.hand_in()
			var hits := range(way.size()).filter(func(j): return way[j] == right[j]).size()
			var says: String = "None of it" if hits == 0 else "Half right" if way.size() == 2 else "One of the three" if hits == 1 else "Two of the three"
			if s.step != step or s.busy or s.picks != way or s.said.size() != 1 or not says in s.said[0]:
				bad.append("%s: %s" % [way, s.said])
			if i % 25 == 0:
				await process_frame
		check(bad.is_empty() and s.step == step, "none of the others goes on, and each is told right (not: %s)" % [bad.slice(0, 5)])
		var had: Array = s.sheets.keys()
		s.picks = right.duplicate()
		s._set_form()
		await _click(_on_form("hand"))
		check(await until(func(): return s.step == step + 1 and not s.busy), "%s: the right one goes on" % f["name"])
		await _still()
		var letters := ["own%d" % (step + 1), "note%d" % (step + 1) if step < 5 else "final"]
		var news: Array = Words.PAPERS.filter(func(p): return p["step"] == step + 1).map(func(p): return p["id"]) + letters
		var came: Array = s.sheets.keys().filter(func(id): return not id in had)
		came.sort()
		news.sort()
		check(came == news and came.all(func(id): return s.sheets[id].visible), "...and brings %s" % ", ".join(came))
		var open: Array = s.sheets.keys().filter(func(id): return s.sheets[id].big)
		check(open == letters or open == [letters[1], letters[0]], "...the two letters open")
		check(not _bounds(s.sheets[letters[0]]).intersects(_bounds(s.sheets[letters[1]])), "...side by side")
		check(s.hints == 0 and s.said.is_empty() and s.picks.all(func(p): return p == null), "...and the form is clean again")
		s.drop_all()
		await _still()
	check(Words.PAPERS.all(func(p): return s.sheets.has(p["id"])) and Words.LETTERS.keys().all(func(id): return s.sheets.has(id)), "at the end every paper has come out")
	check(_on_form("solved") != Vector2.INF and _on_form("unsolved") != Vector2.INF and _on_form("hand") == Vector2.INF, "and the form asks for a stamp")


# ---------------------------------------------------------------- the stamps and the endings

func _players() -> Array:
	return s.find_children("*", "AudioStreamPlayer", true, false) + s.find_children("*", "AudioStreamPlayer2D", true, false)


# Up to the shelf with its buttons; says whether anything was heard on the way.
func _to_shelf() -> bool:
	var heard := [false]
	check(await until(func():
		heard[0] = heard[0] or _players().any(func(p): return p.playing)
		return s.ending != null and s.ending._buttons >= 1.0), "to the shelf")
	return heard[0]


func _ids() -> Array:
	return s.ending.hots.map(func(h): return h["id"])


func _ends() -> void:
	Progress.reset_memory()
	var asked := []
	var picked := []
	var stamps := []
	var wire := func():                        # (as main does)
		s.stamped.connect(func(kind): stamps.append(kind))
		s.reward = func():
			Progress.give_choice("box27")
			asked.append(Progress.choices_left() > 0)
			return asked[-1]
		s.pick_reward = func():
			picked.append(1)
			s.ending.reward_taken()
	await _at(6)
	wire.call()
	check(_players().is_empty(), "the desk has no sound")
	s._name.text = "Pip"
	s._name.text_changed.emit("Pip")
	await _click(_on_form("solved"))
	check(s.stamped_as == "solved" and stamps == ["solved"] and asked == [true], "SOLVED: the stamp is told, and the reward asked for")
	await _click(_on_form("unsolved"))
	check(stamps == ["solved"] and asked.size() == 1, "only one stamp at a time")
	var heard := await _to_shelf()
	check(s.ending.rung == 12 and heard, "the bell rings twelve times (%d)" % s.ending.rung)
	check(s.ending.clerk == "Pip" and s.ending._num["text"] == "TWELVE", "...counted, for Pip")
	check(_ids() == ["reward", "again", "pack", "leave"], "under the shelf: %s" % [_ids()])
	await _click(_on_end("reward"))
	check(picked.size() == 1 and _ids() == ["again", "pack", "leave"], "the voucher's button picks it, and is gone once it is taken")
	Progress.data()["choices"]["box27"] = "a piece"        # (spent)
	await _click(_on_end("again"))
	check(s.ending == null and await _still(), "the ink comes out")
	check(s.step == 6 and s.stamped_as == "" and s.sig == "Pip" and s._name.text == "Pip" and s.sheets.size() == 8 + Words.PAPERS.size() + Words.LETTERS.size(), "...back at the desk, with everything there")
	check(s.what_at(_on_form("solved")) == "solved" and s.what_at(_on_form("unsolved")) == "unsolved", "...and both stamps still to be had")
	await _click(_on_form("unsolved"))
	heard = await _to_shelf()
	check(s.ending.kind == "unsolved" and s.ending.rung == 0 and not heard, "UNSOLVED: the bell never rings, nothing is heard")
	check(asked == [true, false] and Progress.data()["choices"].size() == 1 and Progress.choices_left() == 0, "asked again, and nothing more is given")
	check(_ids() == ["again", "pack", "leave"], "...so there is no button for it")
	check(FileAccess.file_exists(Screen.save_path()), "the place is still saved")
	await _click(_on_end("pack"))
	await frames(3)
	check(s.step == -1 and s.ending == null and s.sheets.is_empty() and s._lid.visible and s._lid.modulate.a == 1.0 and not s._mark.visible, "packed again: a shut box")
	check(not FileAccess.file_exists(Screen.save_path()) and Screen.load_place().is_empty() and told.is_empty(), "...and no saved place")
	await _click(Vector2(s.W, s.H) * 0.5)
	await _still()
	check(s.step == 0 and s.sheets.size() == FIRST and s.sheets["memo"].big and s.sig == "", "...which opens as for somebody new")
	# leaving; skipping; and when there is a button for the voucher
	for w in [["unsolved", true, true, "button"], ["solved", true, false, "escape"], ["solved", false, true, "gone"], ["unsolved", null, true, "gone"]]:
		await _at(6)
		if w[1] != null:
			s.reward = func(): return w[1]
		if w[2]:
			s.pick_reward = func(): pass
		s.stamp(w[0])
		await until(func(): return s.ending != null)
		s.ending.hurry = 4.0                   # (so slow that it can be skipped)
		await frames(3)
		check(s.ending.hots.size() == 1 and not s.ending.on_shelf, "%s: the film can be skipped" % w[0])
		if w[3] == "button":
			await _click(_on_end("skip"))
		else:
			await _key(KEY_ESCAPE)
		s.ending.hurry = 60.0
		check(await until(func(): return s.ending.on_shelf, 3.0) and s.ending.rung <= 1 and told.is_empty(), "...on to the shelf")
		await _to_shelf()
		check(_ids() == (["reward"] if w[1] == true and w[2] else []) + ["again", "pack", "leave"], "reward %s, pick_reward %s: %s" % [w[1], w[2], _ids()])
		var was := s
		if w[3] == "button":
			await _click(_on_end("leave"))
		elif w[3] == "escape":
			await _key(KEY_ESCAPE)
		else:                                  # (a round begins)
			s.close()
		await frames(2)
		check(told == (["closed"] if w[3] == "gone" else ["closed", "to_map"]) and not is_instance_valid(was), "...left: %s" % [told])
		check(Screen.load_place().get("step") == 6.0, "...the place kept")
	# the saved place gone meanwhile: the ink still comes out
	await _at(6, {"sig": "Ana"})
	s.stamp("solved")
	await until(func(): return s.ending != null)
	s.ending.escape()
	await _to_shelf()
	SafeFile.forget(Screen.save_path())
	await _click(_on_end("again"))
	await _still()
	check(s.step == 6 and s.sig == "Ana" and s.sheets["final"].big, "the ink comes out without a saved place too")
	# the names on the shelf
	var wrong := []
	for name in Words.CLERKS + ["the new clerk", "Bartholomew Featherston", "WWWWWWWWWWWWWWWWWWWWWW", "W W W W W W W W W W W", "Wwwwwwwwwww Wwwwwwwwww"]:
		for u in [0.6, 1.0, 1.33]:
			var f: Dictionary = Ending.clerk_words(name.left(22), u)
			if f["w"] > Ending.ONE.x - 20.0 or f["h"] > 34.0:
				wrong.append("%s: %.0f x %.0f" % [name, f["w"], f["h"]])
	check(wrong.is_empty(), "every clerk's name fits the label (not: %s)" % [wrong])


# ---------------------------------------------------------------- the saved place

func _place() -> void:
	# (question four has three blanks)
	await _at(3, {"sig": "Pip T"})
	s.open_pick(0)
	s.choose(4)
	s.open_pick(1)
	s.choose("witch")
	s.hint()
	s.hint()
	var was := [s.step, s.picks, s.hints, _plain(s.said), s.sig]
	var lay: Array = s.sheets.keys()
	await _key(KEY_ESCAPE)
	check(told == ["closed", "to_map"], "Esc puts it away")
	await _opened()
	check([s.step, s.picks, s.hints, _plain(s.said), s.sig] == was and typeof(s.picks[0]) == TYPE_INT, "opened again: the same question, picks, hints and words (%s)" % [was.slice(0, 3)])
	check(s.sheets.keys() == lay and not s.any_open() and s.sheets.values().all(func(it): return not it.fresh), "...the same papers, nothing new about them")
	s.open_pick(2)
	s.choose(0)
	s.hand_in()
	was = [s.step, s.picks, s.hints, _plain(s.said), s.sig]
	s.close()
	await _opened()
	check([s.step, s.picks, s.hints, _plain(s.said), s.sig] == was and "One of the three" in was[3], "...and what a wrong answer was told")
	for i in 2:
		s.hint()
	was = [s.step, s.picks, s.hints, _plain(s.said), s.sig]
	s.close()
	await _opened()
	check([s.step, s.picks, s.hints, _plain(s.said), s.sig] == was and s.hints == 4 and s.what_at(_on_form("ask")) == "form", "...and that Soot has told")
	await _at(6, {"sig": "Pip T"})
	check(s._name.text == "Pip T", "...and the name")
	# a file somebody has been at, or half a one
	var good := {"step": 3, "hints": 1, "picks": [4, "imp", 2], "said": [], "sig": "Pip"}
	_write(good)
	SafeFile.write(Screen.save_path(), JSON.stringify(good.merged({"step": 4, "picks": []}, true)).to_utf8_buffer(), Screen._whole, 0.0)
	var cut := FileAccess.open(Screen.save_path(), FileAccess.WRITE)
	cut.store_string("{\"step\": 4, \"hi")
	cut.close()
	await _opened()
	check(s.step == 3 and s.picks == [4, "imp", 2], "half a file: the copy before it is used")
	var bad := []
	for what in ["", "{\"step\": 3, \"pi", "[1, 2, 3]", "null", PackedByteArray([0, 0, 0, 255, 254, 7]), {"step": 99, "picks": [], "said": []}, {"step": -3, "picks": [], "said": []},
			{"step": "two", "picks": [], "said": []}, {"step": 3}, {"step": 3, "picks": 4, "said": "x"}]:
		_write(what)
		await _opened()
		if s.step != 0 or s.sheets.size() != FIRST:
			bad.append("%s: step %d" % [what, s.step])
		else:
			bad.append_array(await _usable(str(what)))
	check(bad.is_empty(), "nothing to be read in it: it begins at the beginning (not: %s)" % [bad.slice(0, 9)])
	bad = []
	var ok := {"step": 3, "hints": 1, "picks": [null, null, null], "said": [], "sig": ""}
	for odd in [{"step": 2.5, "picks": [1, 2, 3, 4, 5, 6], "hints": 99}, {"step": 1, "picks": [null, "eaten"], "hints": -2, "said": [5]}, {"step": 0, "picks": [3, 99], "hints": {}, "said": [null, true]},
			{"picks": ["imp"], "hints": "two", "said": [{"x": 1}]}, {"picks": [99, "nobody", -7], "hints": null, "said": [{"c": 3}]}, {"picks": ["imp", 4, "the Slow One"], "said": [{"s": {"hand": "nobody"}, "c": ["x"]}]},
			{"picks": [{}, [], true], "hints": 1e300, "said": [{"s": {"px": "big"}, "c": ["x"]}]}, {"picks": [1e300, "", 2.5], "hints": 4, "said": [[["x"]]]}, {"said": ["x ".repeat(5000)]},
			{"hints": 0, "said": [{"s": {"px": 900}, "c": ["x"]}]}, {"step": 6, "picks": [1, 2], "sig": "W".repeat(500)}, {"step": 6, "sig": null, "said": ["x"]}, {"step": 6, "sig": {"a": 1}, "hints": 3}]:
		_write(ok.merged(odd, true))
		await _opened()
		bad.append_array(await _usable(str(odd).left(60)))
	check(bad.is_empty(), "nonsense in it: a desk that can be used (not: %s)" % [bad.slice(0, 9)])
	# start over
	await _at(2, {"sig": "Pip"})
	await _click(_on_form("again"))
	check(s.step == 2 and "Sure" in s.hots.filter(func(h): return h["id"] == "again")[0]["text"] and FileAccess.file_exists(Screen.save_path()), "Start over asks first")
	s._sure = Time.get_ticks_msec() - 1
	await frames(2)
	check(s.hots.filter(func(h): return h["id"] == "again")[0]["text"] == "Start over", "...for a while")
	await _click(_on_form("again"))
	check(s.step == 2, "...and then asks again")
	await _click(_on_form("again"))
	check(s.step == -1 and s.sheets.is_empty() and not FileAccess.file_exists(Screen.save_path()), "the second click does it: a shut box, nothing saved")
	s.close()
	await _opened()
	check(s.step == 0 and s.sig == "" and s.sheets.size() == FIRST, "...and it stays forgotten")
	# ...and over again while the first paper is still to be opened
	s.queue_free()
	SafeFile.forget(Screen.save_path())
	await _shut(6.0)
	s.open_box()
	await until(func(): return s.step == 0 and not s.busy)
	s.start_over()
	s.open_box()
	check(await until(func(): return s.step == 0 and not s.busy and s.any_open()) and s.sheets.size() == FIRST, "started over in the very moment the papers were out")


# What is wrong with the desk after such a file: it has to have a question, take an answer and a hint, and keep its place.
func _usable(what: String) -> Array:
	var out := []
	if s.step < 0 or s.step > 6 or s.busy or s._form_at != 0.0:
		return ["%s: step %d" % [what, s.step]]
	if s.hints < 0 or s.hints > 4 or s.sig.length() > 22 or not s.sig is String:
		out.append("%s: hints %d, name %s" % [what, s.hints, s.sig])
	out.append_array(_form_wrong().map(func(w): return "%s: %s" % [what, w]))
	if s.step < 6:
		var blanks: Array = Words.FORM[s.step]["blanks"]
		if s.picks.size() != blanks.size():
			out.append("%s: picks %s" % [what, s.picks])
		for j in blanks.size():
			if s.picks[j] != null and not _keys(blanks[j]).any(func(v): return typeof(v) == typeof(s.picks[j]) and v == s.picks[j]):
				out.append("%s: picks %s" % [what, s.picks])
		s.hint()
		for j in blanks.size():
			s.open_pick(j)
			s.choose(blanks[j]["right"])
		s.hint()
	await frames(2)
	s.save()
	if Screen.load_place().get("step") != float(s.step):
		out.append("%s: not saved" % what)
	var wrong := errors.take()
	if not wrong.is_empty():
		out.append("%s: %s" % [what, wrong[0]])
	return out


# ---------------------------------------------------------------- mouse and keys

func _hands() -> void:
	SafeFile.forget(Screen.save_path())
	await _shut()
	check(s.what_at(Vector2(s.W, s.H) * 0.5) == "box" and s.sheets.is_empty(), "the box is shut")
	await _click(Vector2(30, 30))
	check(s.step == -1, "a click beside it does nothing")
	await _click(Vector2(s.W, s.H) * 0.5)
	await _still()
	check(s.step == 0 and s.sheets["memo"].big, "a click on it opens it, with the memo to read")
	await _click(_spot(s.sheets["memo"]))
	await _still()
	check(not s.any_open(), "a click puts the memo down")
	var hall: Node2D = s.sheets["hall"]
	var door: Node2D = s.sheets["door"]
	var rules: Node2D = s.sheets["rules"]
	await _click(_spot(hall))
	await _still()
	check(hall.big and is_equal_approx(hall.scale.x, 1.3) and hall.rotation == 0.0, "a click opens a paper")
	# turning
	await _click(_spot(hall), MOUSE_BUTTON_RIGHT)
	await _still()
	check(hall.side == 1 and hall.big, "right-click turns it over")
	await _click(s.turn_button(hall).get_center())
	await _still()
	check(hall.side == 0 and hall.big, "so does the button under it")
	await _key(KEY_SPACE)
	await _still()
	check(hall.side == 1, "and Space")
	await _key(KEY_T)
	await _still()
	check(hall.side == 0, "and T")
	# the wheel
	var p := _spot(hall)
	await _click(p, MOUSE_BUTTON_WHEEL_UP)
	await _click(p, MOUSE_BUTTON_WHEEL_UP)
	await _still()
	check(is_equal_approx(hall.s, 1.3 * 1.21), "the wheel makes it bigger (%.2f)" % hall.s)
	for i in 3:
		await _click(p, MOUSE_BUTTON_WHEEL_DOWN)
	await _still()
	check(is_equal_approx(hall.s, 1.3 / 1.1), "and smaller (%.2f)" % hall.s)
	for i in 40:
		_button(p, MOUSE_BUTTON_WHEEL_UP, true)
	await _still()
	var most: float = hall.s
	for i in 60:
		_button(p, MOUSE_BUTTON_WHEEL_DOWN, true)
	await _still()
	check(is_equal_approx(most, 3.2) and is_equal_approx(hall.s, 0.5), "...within reason (%.2f to %.2f)" % [hall.s, most])
	await _click(_spot(hall))
	await _still()
	check(not hall.big and is_equal_approx(hall.scale.x, hall.rest) and hall.position.is_equal_approx(hall.home), "put down it is small again, in its place")
	var size_was: float = door.s
	await _click(_spot(door), MOUSE_BUTTON_WHEEL_UP)
	check(door.s == size_was and not door.big, "the wheel does nothing to one that lies there")
	await _click(_spot(rules), MOUSE_BUTTON_RIGHT)
	await _still()
	check(rules.side == 0 and not rules.big, "nor right-click to one with nothing on its back")
	await _click(_spot(door), MOUSE_BUTTON_RIGHT)
	await _still()
	check(door.side == 1 and not door.big, "one that has something there turns over where it lies")
	await _click(_spot(door), MOUSE_BUTTON_RIGHT)
	await _still()
	# two at once
	await _click(_spot(rules))
	await _still()
	var at := _spot(door)
	if at == Vector2.INF:
		at = door.position
		s.lift(door)
	else:
		await _click(at)
	await _still()
	var desk := Rect2(0, 0, s.D, s.H)
	check(rules.big and door.big and not _bounds(rules).intersects(_bounds(door)) and desk.encloses(_bounds(rules)) and desk.encloses(_bounds(door)), "two at once lie side by side")
	await _key(KEY_ESCAPE)
	await _still()
	check(not s.any_open() and told.is_empty(), "Esc puts both down")
	# moving
	var from := _spot(door)
	var home: Vector2 = door.position
	await _drag(from, from + Vector2(240, 130))
	await _still()
	check(not door.big and door.own and door.position.is_equal_approx(home + Vector2(240, 130)) and s.sheet_at(door.position) == door, "dragging moves it without opening it")
	await _drag(_spot(rules), Vector2(900, 700))
	await _click(_spot(door))
	await _still()
	check(door.big, "...a click still opens it")
	await _click(_spot(door))
	await _still()
	check(not door.big and door.position.is_equal_approx(home + Vector2(240, 130)), "...and it goes back to where it was put")
	await _click(_spot(door))
	await _still()
	from = _spot(door)
	await _drag(from, from + Vector2(-150, 0))
	await _still()
	check(door.big and door.moved, "an open one can be moved as well")
	home = door.position
	await _click(_spot(door))
	await _still()
	check(not door.big and door.position.is_equal_approx(home), "...and is put down there")
	await _drag(_spot(door), Vector2(-400, 5000))
	await _still()
	check(Rect2(0, 0, s.D, s.H).has_point(door.position) and _spot(door) != Vector2.INF, "none can be lost over the edge")
	await _drag(_spot(door), home)
	# the form
	await _click(_on_form("hand"))
	check(s.said.is_empty() and s.step == 0, "with blanks left it can't be handed in")
	await _click(_on_form("blank0"))
	check(s.menu.size() == 8 and s._pick_for == 0, "a blank opens its list: the eight")
	await _key(KEY_ESCAPE)
	check(s.menu.is_empty() and told.is_empty() and s.picks[0] == null, "Esc shuts it")
	await _click(_on_form("blank1"))
	check(s.menu.size() == 5 and s._pick_for == 1, "the other one has its own")
	await _click(_on_form("leave"))
	check(s.menu.is_empty() and told.is_empty() and s.picks[1] == null, "a click beside it, even on a button, only shuts it")
	await _click(_on_form("blank1"))
	await _click(s._pick_r.position + Vector2(3, 3))
	check(s.menu.size() == 5, "one on its edge doesn't")
	await _click(s._pick_r.position + s.menu[2]["r"].get_center())
	check(s.menu.is_empty() and s.picks == [null, 2], "a click on a line fills it in")
	await _click(_on_form("blank0"))
	await _click(s._pick_r.position + s.menu[0]["r"].get_center())
	check(s.picks == ["bouncer", 2], "and the other")
	await _click(_on_form("hand"))
	check(s.step == 0 and s.said.size() == 1 and "Half right" in s.said[0], "handed in, half right")
	await _click(_on_form("blank0"))
	await _click(s._pick_r.position + s.menu[Words.WHO.keys().find("saucier")]["r"].get_center())
	check(s.said.is_empty(), "a new answer takes the words away")
	await _click(_on_form("hand"))
	check(s.step == 1 and await until(func(): return not s.busy) and s.sheets["own1"].big and s.sheets["note1"].big, "and right")
	await _click(Vector2(6, 6))
	await _still()
	check(not s.any_open(), "a click on the bare desk puts everything down")
	await _click(_on_form("leave"))
	await frames(2)
	check(told == ["closed", "to_map"] and not is_instance_valid(s), "Back to the map: it closes, then asks for the map")
	# the name
	await _at(6)
	hall = s.sheets["hall"]
	await _click(_spot(hall))
	await _still()
	check(hall.big and s._last == hall and hall.two_sided(), "(a paper with a back lies open)")
	await _click(s._name.get_rect().get_center() / s.k)
	check(s._name.has_focus(), "a click on the line for the name")
	await _type("Tim T t")
	await _still()
	check(s._name.text == "Tim T t" and s.sig == "Tim T t", "a name with spaces and T's in it (%s)" % s._name.text)
	check(hall.side == 0 and hall.big and not _turns(hall), "...turns no paper over")
	await _type("x".repeat(40))
	check(s.sig.length() == 22, "22 letters at the most")
	check(Screen.load_place()["sig"] == s.sig, "it is saved")
	await _key(KEY_ESCAPE)
	check(not s._name.has_focus() and hall.big and told.is_empty(), "Esc: out of the name first")
	await _key(KEY_T)
	await _still()
	check(hall.side == 1, "(T turns papers again)")
	await _key(KEY_ESCAPE)
	await _still()
	check(not s.any_open() and told.is_empty(), "then the paper down")
	var was := s
	for i in 2:                                # (twice at once: still only one goodbye)
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.pressed = true
		vp.push_input(e)
	await frames(2)
	check(told == ["closed", "to_map"] and not is_instance_valid(was), "then out (%s)" % [told])
	await _shut()
	check(s.what_at(s._way_out().get_center()) == "leave", "there is a way out beside the shut box")
	await _click(s._way_out().get_center())
	check(told == ["closed", "to_map"], "...that works")
	await _shut()
	await _key(KEY_ESCAPE)
	check(told == ["closed", "to_map"], "so does Esc")


# ---------------------------------------------------------------- clicking about while things move, and other windows

func _wild() -> void:
	var sub := SubViewport.new()
	sub.disable_3d = true
	sub.size = SIZES[1]
	root.add_child(sub)
	on = sub
	vp = sub
	# a window that changes its size
	await _at(4)
	var far: Node2D = s.sheets["door"]
	await _drag(_spot(far), Vector2(s.D - 60.0, 500.0))
	await _still()
	s.lift(s.sheets["memo"])
	await _still()
	s.lift(s.sheets["sketch"])
	await _still()
	var off := []
	for size in [SIZES[3], SIZES[0], Vector2i(2560, 1080), Vector2i(1024, 768), Vector2i(700, 1200), SIZES[1], SIZES[2]]:
		sub.size = size
		await frames(3)
		for it: Node2D in s.sheets.values():
			var room := Rect2(0, 0, s.D + 7.0, s.H)
			if it.big and not room.encloses(_bounds(it)) or not room.has_point(it.position):
				off.append("%s at %s: %s" % [it.id, size, _bounds(it)])
		if s.size != Vector2(size) or not _form_wrong().is_empty():
			off.append("the form at %s: %s" % [size, _form_wrong()])
	check(s.sheets["memo"].big and s.sheets["sketch"].big and off.is_empty(), "the window gets another size: open papers stay open, and all of them on the desk (not: %s)" % [off])
	sub.size = SIZES[0]
	# closed at every moment there is
	var early := []
	for wait in [0, 3, 9, 20]:
		for step in [0, 4]:
			if step == 0:
				SafeFile.forget(Screen.save_path())
			else:
				_write({"step": step, "hints": 0, "picks": [], "said": [], "sig": ""})
			await _shut(8.0)
			_click(Vector2(s.W, s.H) * 0.5)
			await frames(2 + wait * 3)
			s.leave()
			await frames(4)
			if told != ["closed", "to_map"] or (Screen.load_place().get("step", 0.0) != step):
				early.append("%d, %d: %s" % [step, wait, told])
	check(early.is_empty(), "closed while the papers still come out of the box (not: %s)" % [early])
	for wait in [0, 12, 40]:
		await _at(5)
		s.hurry = 8.0
		s.picks = [1, 1]
		s.hand_in()
		await frames(wait * 2)
		s.close()
		await frames(3)
		if Screen.load_place().get("step") != 6.0:
			early.append("answer, %d" % wait)
	check(early.is_empty(), "...while an answer brings its letters: it counts (not: %s)" % [early])
	for kind in ["solved", "unsolved"]:
		for wait in [0, 40, 150]:
			await _at(6)
			s.hurry = 12.0
			s.stamp(kind)
			if wait > 40:
				await until(func(): return s.ending != null)
			await frames(wait)
			s.close()
			await frames(3)
			if Screen.load_place().get("step") != 6.0 or told != ["closed"]:
				early.append("%s, %d" % [kind, wait])
	check(early.is_empty(), "...in the middle of an ending (not: %s)" % [early])
	# and somebody who clicks on everything, all the time
	var r := RandomNumberGenerator.new()
	r.seed = 27
	for from in [0, 6]:
		var saw := {"step": 0, "film": 0, "shelf": 0, "left": 0}
		SafeFile.forget(Screen.save_path())
		await _shut(30.0)
		for i in 6000:
			if i > 700 and saw["step"] > 2 and (from == 0 or saw["film"] > 60 and saw["shelf"] > 60):
				break
			if not is_instance_valid(s) or s.is_queued_for_deletion() or from > 0 and s.step < 0 and not s.busy and s._saved.is_empty():
				saw["left"] += 1
				if from > 0:
					_write({"step": from, "hints": 0, "picks": [], "said": [], "sig": "Pip"})
				await _shut(30.0)
			if i % 200 == 199:
				sub.size = SIZES[r.randi() % 4]
			if i % 30 == 0 and s.step in range(6):
				s._close_pick()
				s.picks = Words.FORM[s.step]["blanks"].map(func(b): return b["right"])
				s.hand_in()
			elif i % 30 == 0 and s.step == 6:
				s.stamp(["solved", "unsolved"][r.randi() % 2])
			saw["step"] = maxi(saw["step"], s.step)
			if s.ending != null:
				saw["shelf" if s.ending.on_shelf else "film"] += 1
			_wildly(r)
			if r.randf() < 0.7:
				await process_frame
		check(saw["step"] > 2 and (from == 0 or saw["film"] > 60 and saw["shelf"] > 60), "clicking wildly, %s: %s" % ["at the end" if from > 0 else "from the start", saw])
	if not is_instance_valid(s) or s.is_queued_for_deletion():
		await _shut(30.0)
	check(await until(func(): return not s.busy or s.ending != null), "...and it still answers")
	s.queue_free()
	await process_frame
	sub.queue_free()
	check(DisplayServer.get_name() != "headless" or AudioServer.get_driver_name() == "Dummy", "(and nothing of this can be heard)")


# Something, somewhere: mostly a click on what can be clicked.
func _wildly(r: RandomNumberGenerator) -> void:
	var p := Vector2(r.randf() * s.W, r.randf() * s.H)
	var n := r.randf()
	if s.ending != null:
		if not s.ending.hots.is_empty() and (s.ending.on_shelf or n < 0.02):
			p = s.ending.hots[r.randi() % s.ending.hots.size()]["r"].get_center()
	elif s.step < 0:
		p = Vector2(s.W, s.H) * 0.5
	elif n < 0.45 and not s.hots.is_empty():
		p = s.hots[r.randi() % s.hots.size()]["r"].get_center() + s._form_corner()
	elif n < 0.6 and not s.menu.is_empty():
		p = s._pick_r.position + s.menu[r.randi() % s.menu.size()]["r"].get_center()
	elif n < 0.9 and not s.sheets.is_empty():
		p = s.sheets.values()[r.randi() % s.sheets.size()].position
	if s.ending == null and s.what_at(p) in ["leave", "again"] and r.randf() < 0.97:
		return
	var what := r.randf()
	if what < 0.6:
		_button(p, MOUSE_BUTTON_LEFT, true)
		if is_instance_valid(s) and r.randf() < 0.8:
			_button(p, MOUSE_BUTTON_LEFT, false)
	elif what < 0.7:
		_button(p, MOUSE_BUTTON_RIGHT, true)
	elif what < 0.8:
		_button(p, MOUSE_BUTTON_WHEEL_UP if r.randf() < 0.5 else MOUSE_BUTTON_WHEEL_DOWN, true)
	elif what < 0.93:
		_move(p, MOUSE_BUTTON_MASK_LEFT)
	elif what < 0.998:
		_key(KEY_T if r.randf() < 0.5 else KEY_SPACE)
	else:
		_key(KEY_ESCAPE)


# ---------------------------------------------------------------- in the game

func _game() -> void:
	SafeFile.forget(Screen.save_path())
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await until(func(): return main.booted, 80.0)
	_beat = Time.get_ticks_msec()
	Progress.reset_memory()
	main._offer_due = false
	var m = main.menus
	var way_in = main.menu_pages["box27"]
	m._shut_all()
	m.go("info")
	main.open_maps()
	await frames(2)
	main.menu_pages["realm"].its().hall()
	m.press("Open Box 27")
	await frames(2)
	s = way_in.box
	check(s != null and s.get_script() == Screen and main._any_panel_open() and s.is_visible_in_tree(), "the hall's card on the map opens it, from the main menu")
	check(s.get_child(s._light.get_index() - 1) is BackBufferCopy, "its light falls on the desk, not on what the menus copied before it")
	main.open_box27()
	check(way_in.box == s and m.find_children("Box27*", "Control", false, false).size() == 1, "...once")
	s.hurry = 60.0
	await _click(Vector2(s.W, s.H) * 0.5)
	await _still()
	check(s.step == 0 and s.sheets["memo"].big, "a click opens the box")
	await _key(KEY_SPACE)
	await _key(KEY_G)
	await _key(KEY_ENTER)
	check(way_in.box == s and m.at("box27") and main.mode == "menu" and not main.chat_edit.visible, "other keys do nothing to the game")
	await _key(KEY_ESCAPE)
	await _still()
	check(way_in.box == s and not s.sheets["memo"].big, "Esc closes the paper, not the box")
	m.jump(0)
	await frames(3)
	check(way_in.box == null and not is_instance_valid(s) and m.at("main"), "off to another page: it is put away")
	main.mode = "online"
	main.open_box27()
	await frames(1)
	check(way_in.box == null and not m.at("box27"), "never while playing online")
	main.mode = "menu"
	main.open_box27()
	await frames(2)
	s = way_in.box
	s.leave()
	await frames(3)
	check(not is_instance_valid(s) and m.at("realm"), "Back to the map: the map")
	# a stamp, its voucher, once
	_write({"step": 6, "hints": 0, "picks": [], "said": [], "sig": "Pip"})
	main.open_box27()
	await frames(2)
	s = way_in.box
	s.hurry = 60.0
	await s.open_box()
	await _still()
	check(Progress.choices_left() == 0 and not main.music.silent, "(no special voucher yet)")
	s.stamp("unsolved")
	await until(func(): return s.ending != null)
	check(not main.music.silent, "UNSOLVED: the music goes on")
	s.ending.escape()
	await until(func(): return s.ending._buttons >= 1.0)
	check(Progress.choices_left() == 1 and "reward" in _ids(), "the first stamp earns a special voucher")
	await _click(_on_end("reward"))
	check(m.windows.size() == 1 and m.windows[-1]["title"] == "Special Voucher", "its button opens the window to spend it in")
	await _key(KEY_ESCAPE)
	await frames(2)
	check(way_in.box == s and m.windows.is_empty() and "reward" in _ids(), "Esc shuts only that window, and the button is still there")
	await _click(_on_end("again"))
	await _still()
	check(s.step == 6 and s.ending == null, "back at the desk")
	for i in 2:
		s.stamp("solved")
		await until(func(): return s.ending != null)
		check(main.music.silent and Progress.choices_left() == 1 and Progress.data()["choices"].size() == 1, "SOLVED: the bell rings alone, and there is no second voucher")
		if i == 0:
			s._again()
			check(not main.music.silent, "the music is back with the desk")
			await _still()
	main._hide_menus()                      # (what a round does that begins)
	await frames(3)
	check(way_in.box == null and not is_instance_valid(s) and not main.music.silent and not main.music.hushed, "...and when a round begins in the middle of that")
