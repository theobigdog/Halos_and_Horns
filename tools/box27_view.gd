# Pictures of Box 27 (box27_screen.gd, box27_ending.gd), hidden and silent, at any size of window.
#   powershell -File tools\render_hidden.ps1 --resolution 1920x1080 -s res://tools/box27_view.gd '--' '--shots=shut,desk:0,open:memo'
#        '--sizes=1920x1080,3440x1440' --out=C:/x/b           pictures: C:/x/b_1920x1080_open_memo.png ...
#   shut, shut2 (with a saved place), desk:<step> (everything lying there), form:<step> (blanks filled in), list:<step>.<blank>, hint:<step>.<how often>,
#   wrong:<step>, open:<paper>, back:<paper>, pair:<paper>+<paper>, letters:<step> (as they come out), stamp:<solved|unsolved>.<seconds after>,
#   end:<solved|unsolved>.<seconds into it>, shelf:<solved|unsolved>
#   --papers=<step>|all: every paper, open, front and back, cut out and put side by side: b_1920x1080_papers_1.png ...
#   --time: opens it, lifts, turns, drags and zooms papers and plays an ending; prints the longest frames
# It keeps its place in user://box27_tool.json, not in the player's file.
extends SceneTree

const Screen = preload("res://scripts/box27_screen.gd")
const Words = Screen.Words

var s: Control
var _out := "box27"
var _last := 0
var _frames: Array = []


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.trim_prefix("--" + name + "=")
		if a == "--" + name:
			return "1"
	return def


func _process(_delta: float) -> bool:
	var now := Time.get_ticks_usec()
	if _last > 0:
		_frames.append((now - _last) / 1000.0)
	_last = now
	return false


func _go() -> void:
	_out = _arg("out", "tools/previews/box27")
	for size in _arg("sizes", "1920x1080").split(","):
		root.size = Vector2i(int(size.get_slice("x", 0)), int(size.get_slice("x", 1)))
		await create_timer(0.2).timeout
		for what in _arg("shots", "").split(",", false):
			await _shot(what)
			await _snap("%s_%s_%s.png" % [_out, size, what.replace(":", "_").replace(".", "_")])
			s.queue_free()
			await process_frame
		if _arg("papers", "") != "":
			await _papers(size, _arg("papers", ""))
		if _arg("time", "") != "":
			await _time(size)
	Screen.SafeFile.forget(Screen.save_path())
	OS.kill(OS.get_process_id())


func _picture() -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _snap(path: String) -> void:
	(await _picture()).save_png(path)
	print("saved %s" % path)


# The desk as it is after `step` answers.
func _at(step: int, extra := {}) -> void:
	Screen.SafeFile.forget(Screen.save_path())
	if step > 0 or not extra.is_empty():
		var d := {"step": step, "hints": 0, "picks": [], "said": [], "sig": "Pip"}.merged(extra, true)
		Screen.SafeFile.write(Screen.save_path(), JSON.stringify(d).to_utf8_buffer(), Screen._whole, 0.0)
	s = Screen.open(root)
	s.hurry = 25.0
	await process_frame
	await s.open_box()
	await create_timer(0.25).timeout
	s.drop_all()
	await create_timer(0.1).timeout


func _step_of(id: String) -> int:
	for p in Words.PAPERS:
		if p["id"] == id:
			return p["step"]
	if id.begins_with("own") or id.begins_with("note"):
		return int(id.right(1))
	return 6 if id == "final" else 0


func _settled() -> void:
	await create_timer(0.35).timeout


func _shot(what: String) -> void:
	var of := what.get_slice(":", 1)
	var step := int(of.get_slice(".", 0))
	var n := of.get_slice(".", 1).to_float()
	match what.get_slice(":", 0):
		"shut", "shut2":
			Screen.SafeFile.forget(Screen.save_path())
			if what == "shut2":
				Screen.SafeFile.write(Screen.save_path(), JSON.stringify({"step": 3, "picks": [], "said": []}).to_utf8_buffer(), Screen._whole, 0.0)
			s = Screen.open(root)
			await _settled()
		"desk":
			await _at(step)
		"form", "wrong":
			await _at(step)
			var blanks: Array = Words.FORM[step]["blanks"]
			for j in blanks.size():
				var keys: Array = Words.WHO.keys() if blanks[j]["list"] is String else range(blanks[j]["list"].size())
				if what.begins_with("wrong"):
					keys.erase(blanks[j]["right"])
				# the longest words there are
				keys.sort_custom(func(a, b): return Screen.word(blanks[j], a).length() > Screen.word(blanks[j], b).length())
				s.open_pick(j)
				s.choose(keys[0])
			if what.begins_with("wrong"):
				s.hand_in()
				await _settled()
		"list":
			await _at(step)
			s.open_pick(int(n))
		"hint":
			await _at(step)
			for i in int(n):
				s.hint()
		"open", "back", "pair":
			var ids := of.split("+")
			await _at(Array(ids).map(_step_of).max())
			for id in ids:
				s.lift(s.sheets[id])
				await _settled()
				if what.begins_with("back"):
					s.turn(s.sheets[id])
					await _settled()
		"letters":
			await _at(step - 1)
			for b in Words.FORM[step - 1]["blanks"]:
				s.picks[Words.FORM[step - 1]["blanks"].find(b)] = b["right"]
			await s.hand_in()
			await _settled()
		"stamp":
			await _at(6)
			s.hurry = 4.0
			s.stamp(of.get_slice(".", 0))
			await create_timer(n).timeout
		"end", "shelf":
			await _at(6)
			s.stamp(of.get_slice(".", 0))
			while s.ending == null:
				await process_frame
			if what.begins_with("end"):
				s.ending.hurry = 1.0
				await create_timer(n).timeout
			else:
				while s.ending._buttons < 1.0:
					await process_frame
				await _settled()


func _papers(size: String, which: String) -> void:
	await _at(6)
	var cut := []
	for id in s.sheets:
		if which != "all" and _step_of(id) != int(which):
			continue
		var it: Node2D = s.sheets[id]
		s.lift(it)
		await _settled()
		for f in it.faces.size():
			if f > 0:
				s.turn(it)
				await _settled()
			var half: Vector2 = it.half() + Vector2(10, 10)
			var r := Rect2i(Rect2((it.position - half) * s.k, half * 2.0 * s.k)).intersection(Rect2i(Vector2i.ZERO, root.size))
			cut.append((await _picture()).get_region(r))
		s.drop(it)
		await create_timer(0.1).timeout
	s.queue_free()
	# in rows
	var n := 1
	var on: Image = null
	var x := 0
	for i in cut.size():
		if on == null or x + cut[i].get_width() > on.get_width():
			if on != null:
				_keep(on, size, n)
				n += 1
			on = Image.create(maxi(root.size.x, cut[i].get_width()), root.size.y, false, cut[i].get_format())
			x = 0
		on.blit_rect(cut[i], Rect2i(Vector2i.ZERO, cut[i].get_size()), Vector2i(x, 0))
		x += cut[i].get_width() + 8
	if on != null:
		_keep(on, size, n)


func _keep(img: Image, size: String, n: int) -> void:
	var path := "%s_%s_papers_%d.png" % [_out, size, n]
	img.save_png(path)
	print("saved %s" % path)


func _note(what: String) -> void:
	var sorted := _frames.duplicate()
	sorted.sort()
	if not sorted.is_empty():
		print("%s: %d frames, middle %.1f ms, longest %s" % [what, sorted.size(), sorted[sorted.size() / 2], sorted.slice(-3).map(func(v): return "%.0f" % v)])
	_frames = []


func _time(size: String) -> void:
	print("--- ", size)
	Screen.SafeFile.forget(Screen.save_path())
	_frames = []
	s = Screen.open(root)
	await create_timer(0.5).timeout
	_note("shut")
	await s.open_box()
	await create_timer(1.0).timeout
	_note("out of the box")
	for n in 6:
		s.picks = Words.FORM[n]["blanks"].map(func(b): return b["right"])
		await s.hand_in()
		_note("answer %d" % (n + 1))
	s.drop_all()
	await create_timer(1.0).timeout
	_frames = []
	await create_timer(1.0).timeout
	_note("everything lying there")
	for id in ["kitchen", "p_witch", "memo"]:
		s.lift(s.sheets[id])
		await create_timer(0.5).timeout
		s.turn(s.sheets[id])
		await create_timer(0.5).timeout
	_note("lift and turn three")
	for i in 20:
		s.zoom(s.sheets["memo"], 1.05, s.sheets["memo"].position)
		await create_timer(0.03).timeout
	_note("wheel")
	s.stamp("solved")
	while s.ending == null:
		await process_frame
	_note("stamp")
	await create_timer(8.0).timeout
	_note("ending")
	s.ending.escape()
	await create_timer(4.0).timeout
	_note("shelf")
	s.queue_free()
	await process_frame
