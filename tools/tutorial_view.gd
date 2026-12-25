# Draws Tutorial cards (scripts/tutorial_card.gd) into pictures or a run of frames, hidden and silent.
#   powershell -File tools\render_hidden.ps1 -s res://tools/tutorial_view.gd '--' '--id=leap,dash' '--stills=1.8,3.9/0.5,2.2' --out=C:/x/s
#        -> C:/x/s_leap_1_8.png ... several cards play side by side in one run; "/" between their moments
#   ... '--' --id=leap --film=C:/x/leap.raw --wav=C:/x/leap.wav      (one card: 24-bit frames for ffmpeg, whose size is
#        printed, and the clip's own sounds, recorded and never played)
#   ... '--' --id=leap,dash --films=C:/x      (the same for several, one after the other: C:/x/leap.raw, C:/x/leap.wav, ...)
#   --loops=2    how many times round, filmed
#   --clip       only the clip (with the marks over it), not the card round it
#   --scale=1.5  how many pixels to one of the card's
#   --quality=0  0 low, 1 medium, 2 high
#   --floor=a,b,c  other ground kinds for its garden and hedge (ground_block.gd), to try them
#   --team=demon the other team's garden and colors (only to look at them)
#   --look=angel:C:/x/outfit.json   what that team wears
#   --voice=C:/x/line.wav --lines=0,4.2     the voice's length and where each sentence starts (it is never played)
# Runs at 30 frames a second by the wall clock: the bodies time their moves by it.
extends SceneTree

const Sfx = preload("res://scripts/sfx.gd")
const FPS := 30.0
var _log: Array = []
var _clock := 0.0
var _left := 0
var _film_to := ""
var _wav_to := ""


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
	if _arg("floor", "") != "":
		load("res://scripts/tutorial_stage.gd").try_floor = Array(_arg("floor", "").split(","))
	var ids := _arg("id", "leap").split(",")
	var stills := _arg("stills", "").split("/")
	_left = ids.size()
	_film_to = _arg("film", "")
	_wav_to = _arg("wav", "")
	if _arg("films", "") != "":
		for id in ids:
			_film_to = "%s/%s.raw" % [_arg("films", ""), id]
			_wav_to = "%s/%s.wav" % [_arg("films", ""), id]
			await _card(id, [])
			await process_frame
		OS.kill(OS.get_process_id())
	for i in ids.size():
		_card(ids[i], Array(stills[i].split(",", false)).map(func(s): return float(s)) if i < stills.size() else [])
	while _left > 0:
		await process_frame
	OS.kill(OS.get_process_id())


func _card(id: String, wants: Array) -> void:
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
	var card = load("res://scripts/tutorial_card.gd").new(id)
	card.team = _arg("team", card.team)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--look="):
			card.looks[a.get_slice("=", 1).get_slice(":", 0)] = JSON.parse_string(FileAccess.get_file_as_string(a.substr(a.find(":") + 1)))
	var voice := _arg("voice", "")
	if voice != "":
		card.voice = AudioStreamWAV.load_from_file(voice)
		card.line_at = Array(_arg("lines", "0").split(",")).map(func(s): return float(s))
	vp.add_child(card)
	card.scale = Vector2.ONE * scale
	card.view.size = Vector2i(card.CLIP * scale)
	card.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	while not card.stage.ready_to_play:
		await process_frame
	print("%s: ready after %d ms" % [id, Time.get_ticks_msec() - t0])
	await card.stage.looped   # (once through unseen: the first use of each effect stalls a frame)
	card.position = Vector2(20, 20)
	card.reset_size()
	await process_frame
	vp.size = Vector2i(card.size * scale) + Vector2i(40, 40)
	vp.size += vp.size % 2
	await process_frame
	var cut := Rect2i(Vector2i.ZERO, vp.size)
	if _arg("clip", "") != "":
		cut = Rect2i(card._over.get_global_rect().position, card.CLIP * scale)
	card.spoke.connect(func(): _log.append(["voice", _clock]))
	card.stage.restart()
	card._heard = false
	card._said = -1.0
	for w in wants.filter(func(s): return s >= card.stage.length):   # (it would wait for ever, holding everybody's render lock)
		print("%s: %.1f s is past the clip's end (%.2f s), left out" % [id, w, card.stage.length])
		wants.erase(w)
	while not wants.is_empty():
		await process_frame
		if card.stage.t >= wants[0]:
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().get_region(cut).save_png("%s_%s_%s.png" % [_arg("out", "card"), id, str(wants[0]).replace(".", "_")])
			wants.pop_front()
	if _film_to != "":
		await _film(card, vp, cut)
	vp.queue_free()
	_left -= 1


func _film(card, vp: SubViewport, cut: Rect2i) -> void:
	var f := FileAccess.open(_film_to, FileAccess.WRITE)
	var rec: AudioEffectRecord = null
	if _wav_to != "":
		AudioServer.add_bus(1)   # (the clips' two channels, joined for the recording: a channel can only send to one before it)
		AudioServer.set_bus_name(1, "film")
		for bus: String in Sfx.CLIP_BUSES:
			AudioServer.set_bus_send(AudioServer.get_bus_index(bus), "film")
		rec = AudioEffectRecord.new()
		AudioServer.add_bus_effect(1, rec)
		rec.set_recording_active(true)
	var n := 0
	var left := [int(_arg("loops", "1"))]
	card.stage.looped.connect(func(): left[0] -= 1)
	var began := Time.get_ticks_usec()
	var late := 0
	while left[0] > 0:
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image().get_region(cut)
		img.convert(Image.FORMAT_RGB8)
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
	if rec != null:
		rec.set_recording_active(false)
		rec.get_recording().save_to_wav(_wav_to)
		for i in 2:
			AudioServer.set_bus_send(AudioServer.get_bus_index(Sfx.CLIP_BUSES[i]), [Sfx.BUS, Sfx.BRIGHT_BUS][i])
		AudioServer.remove_bus(AudioServer.get_bus_index("film"))
	print("film %dx%d, %d frames, %d late, took %.2f s for %.2f s" % [cut.size.x, cut.size.y, n, late, (Time.get_ticks_usec() - began) / 1000000.0, n / FPS])
	for l in _log:
		print("sound %s %.3f" % [l[0], l[1]])
