# Draws a Tutorial card (scripts/tutorial_card.gd) into pictures or a run of frames, hidden and silent.
#   powershell -File tools\render_hidden.ps1 -s res://tools/tutorial_view.gd '--' --id=leap '--stills=1.8,3.9,4.1,5.0' --out=C:/x/leap
#   ... '--' --id=leap --film=C:/x/leap.raw --loops=2        (24-bit frames for ffmpeg; its size and the sounds' times are printed)
#   --clip       only the clip, not the card round it
#   --scale=1.5  how many pixels to one of the card's
#   --team=demon  the other team's garden and colors (only to look at them)
#   --quality=0  0 low, 1 medium, 2 high
#   --note=a_small_remark    printed under the card (underscores for spaces)
#   --voice=C:/x/line.wav --lines=0,4.2     the voice's length and where each sentence starts (it is never played)
# Runs at 30 frames a second by the wall clock: the bodies time their moves by it.
extends SceneTree

const FPS := 30.0
var _log: Array = []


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
	load("res://scripts/keybinds.gd").setup({})
	var q := int(_arg("quality", "2"))
	load("res://scripts/graphics.gd").quality = q
	load("res://scripts/effects.gd").quality = q
	var scale := float(_arg("scale", "1.5"))
	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.size = Vector2i(1200, 1400)
	vp.disable_3d = true
	get_root().add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp.add_child(bg)
	var t0 := Time.get_ticks_msec()
	var card = load("res://scripts/tutorial_card.gd").new(_arg("id", "leap"))
	card.team = _arg("team", card.team)
	var voice := _arg("voice", "")
	if voice != "":
		card.voice = AudioStreamWAV.load_from_file(voice)
		card.line_at = Array(_arg("lines", "0").split(",")).map(func(s): return float(s))
	vp.add_child(card)
	card.scale = Vector2.ONE * scale
	card.view.size = Vector2i(card.CLIP * scale)
	card.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	print("card made in %d ms" % (Time.get_ticks_msec() - t0))
	while not card.stage.ready_to_play:
		await process_frame
	print("bodies ready after %d ms" % (Time.get_ticks_msec() - t0))
	# (once through unseen: the first use of each effect stalls a frame)
	await card.stage.looped
	await card.stage.looped
	card.position = Vector2(20, 20)
	card.reset_size()
	await process_frame
	var whole := Vector2i(card.size * scale) + Vector2i(40, 40)
	if _arg("note", "") != "":
		var l := Label.new()
		l.text = _arg("note", "").replace("_", " ")
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
		l.position = Vector2(26, whole.y - 12)
		vp.add_child(l)
		whole.y += 36
	whole += whole % 2
	var only_clip := _arg("clip", "") != ""
	if only_clip:
		vp = card.view
	else:
		vp.size = whole
	await process_frame
	card.sounded.connect(func(what): _log.append([what, _clock]))
	card.stage.restart()
	card._over.clear()
	card._heard = false
	card._said = -1.0
	var stills := _arg("stills", "")
	if stills != "":
		var wants := Array(stills.split(",")).map(func(s): return float(s))
		while not wants.is_empty():
			await process_frame
			if card.stage.t >= wants[0]:
				await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				img.save_png("%s_%s.png" % [_arg("out", "leap"), str(wants[0]).replace(".", "_")])
				print("still at %.2f" % card.stage.t)
				wants.pop_front()
	var film := _arg("film", "")
	if film != "":
		var f := FileAccess.open(film, FileAccess.WRITE)
		var n := 0
		var loops := int(_arg("loops", "1"))
		var left := [loops]
		card.stage.looped.connect(func(): left[0] -= 1)
		var began := Time.get_ticks_usec()
		var late := 0
		var size := Vector2i.ZERO
		while left[0] > 0:
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			size = img.get_size()
			f.store_buffer(img.get_data())
			n += 1
			_clock = n / FPS
			var due := began + int(n * 1000000.0 / FPS)
			var now := Time.get_ticks_usec()
			if now < due:
				OS.delay_usec(due - now)
			else:
				late += 1
			await process_frame
		f.close()
		print("film %dx%d, %d frames, %d late, took %.2f s for %.2f s" % [size.x, size.y, n, late, (Time.get_ticks_usec() - began) / 1000000.0, n / FPS])
		for l in _log:
			print("sound %s %.3f" % [l[0], l[1]])
	OS.kill(OS.get_process_id())


var _clock := 0.0
