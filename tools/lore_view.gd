# Draws the Lore book (scripts/lore_screen.gd) into pictures, hidden and silent, at any size.
#   powershell -File tools\render_hidden.ps1 -s res://tools/lore_view.gd '--' --size=1920x1080 --out=C:/x/lore
#        -> C:/x/lore_1920x1080_01_lands.png ...
#   --size=1280x720,1920x1080@1.5   several sizes ("@1.5": the text that much bigger, as in Settings)
# (The book alone, as big as its page gives it on such a screen. With the page round it: menu_view.gd --only=lore)
#   --only=fortress,blank           only these pages
#   --turn                          and one in the middle of a page's turn
#   --text=C:/x/lore.md             writes all the words to a file, and draws nothing (works with --headless too)
extends SceneTree

const Story = preload("res://scripts/lore_text.gd")


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.trim_prefix("--" + name + "=")
		if a == "--" + name:
			return "1"
	return def


func _go() -> void:
	if _arg("text", "") != "":
		var f := FileAccess.open(_arg("text", ""), FileAccess.WRITE)
		f.store_string(Story.as_markdown())
		f.close()
		for c in Story.CHAPTERS:
			var words := 0
			for p: String in c["page"]:
				words += p.split(" ", false).size()
			print("%s: %d words" % [c["id"], words])
		quit()
		return
	var only := _arg("only", "").split(",", false)
	for size in _arg("size", "1920x1080").split(","):
		var vp := SubViewport.new()
		vp.disable_3d = true
		vp.size = Vector2i(int(size.get_slice("x", 0)), int(size.get_slice("x", 1).get_slice("@", 0)))
		if "@" in size:
			vp.size_2d_override = Vector2i(Vector2(vp.size) / float(size.get_slice("@", 1)))
			vp.size_2d_override_stretch = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var began := Time.get_ticks_msec()
		var Kit = load("res://scripts/menu_kit.gd")
		Kit.measure(vp.size_2d_override if "@" in size else vp.size, float(size.get_slice("@", 1)) if "@" in size else 1.0)
		var s = load("res://scripts/lore_screen.gd").new()
		s.size = Vector2(1330, 848) * Kit.u
		s.position = (Vector2(vp.size_2d_override if "@" in size else vp.size) - s.size) * 0.5
		vp.add_child(s)
		print("%s: opened in %d ms, k %.3f" % [size, Time.get_ticks_msec() - began, s.k])
		for i in s.pages():
			var id: String = Story.CHAPTERS[i]["id"] if i < Story.CHAPTERS.size() else "blank"
			if not only.is_empty() and not id in only:
				continue
			s.go(i)
			s._settle()
			await _shot(vp, "%s_%02d_%s" % [size, i + 1, id])
			print("  %s: letters %s, left ends %.0f, right ends %.0f of %.0f" % [id, s.letters_used.get(i), s._left.get_meta("ends", 0.0), s._right.get_meta("ends", 0.0), s.page.y - s.foot - s.TOP])
		if _arg("turn", "") != "":
			s.go(2)
			s._settle()
			s.go(3)
			for part in [[0.09, "a"], [0.26, "b"]]:
				s._turning.pause()
				s._turning.custom_step(part[0] if part[1] == "a" else part[0] - 0.09)
				await _shot(vp, "%s_turn_%s" % [size, part[1]])
		vp.queue_free()
		await process_frame
	OS.kill(OS.get_process_id())


func _shot(vp: SubViewport, name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s_%s.png" % [_arg("out", "lore"), name.replace("@", "_ui").replace(".", "_")])
