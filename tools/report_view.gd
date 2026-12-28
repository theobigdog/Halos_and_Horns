# Pictures of "Save a report" in the real game, hidden and silent, with an invented log and invented names (never this PC's own):
# its window, its buttons in Settings and in the paused menu, and the title screen's line after a game that ended by itself.
#   powershell -File tools\render_hidden.ps1 -s res://tools/report_view.gd '--' --size=1280x720,1920x1080 --out=C:/x/r
#        -> C:/x/r_1920x1080_window.png, _saved, _settings, _paused, _title
extends SceneTree

const Settings = preload("res://tools/settings_view.gd")
const DIR := "user://report_view"
const LOG := "Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org\nVulkan 1.4.341 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 Laptop GPU\n\nboot: scripts read in 912 ms\nboot: start at 0 ms (the engine started 4133 ms before)\nboot: ready at 9167 ms\n[game] version 0.21.0 on Windows\n"
const ROUND := "[net] map: Battleground (2.1 s)\n[net] rules: Standard rules\n[net] outfits for 4 players\n[chat] (All) Wobbletop: hello\n[news] Wobbletop redeemed Pipkin!\n[news] Pipkin is the LAST demon standing!\n[xp] +150 XP (Round 100, Win 50)\n"


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.trim_prefix("--" + name + "=")
	return def


func _put(called: String, text: String) -> void:
	var f := FileAccess.open(DIR.path_join(called), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_put("godot.log", LOG + ROUND + "WARNING: [relay] this game stood still for 3.4 s (the line to the relay was kept going)\n".repeat(4))
	_put("godot2026-12-19T13.48.50.log", LOG + ROUND.repeat(3) + "ERROR: Couldn't wait for Vulkan fence (VkResult error -4).\n   at: fence_wait (drivers/vulkan/rendering_device_driver_vulkan.cpp:3055)\n")
	_put("godot2026-12-19T13.26.29.log", LOG + ROUND + "[closing] asked to close (menu): x\n[closing] the scene is gone: the rest is the engine's\n")
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.booted:
		await process_frame
	if main._offer != null and main._offer.visible:
		main._answer_offer(false)
	main.close_tutorial()
	main.name_edit.text = "Snowcap"
	main.address_edit.text = ""
	main.report.log_path = DIR + "/godot.log"
	main.report.crashed = {"at": 1840.0, "began": 1000.0, "where": "in somebody's game through the relay server, hunting, on Battleground", "graphics": "Medium",
			"frames": "In rounds, the last 5.0 minutes: 118 frames a second on average, 74 in the slowest 10 seconds, longest single frame 61 ms"}
	main.offer_report()
	await create_timer(6.0).timeout   # (the title's set fades in)
	for want in _arg("size", "1920x1080").split(","):
		root.size = Vector2i(int(want.get_slice("x", 0)), int(want.get_slice("x", 1)))
		await create_timer(0.6).timeout
		main._report_line.visible = true
		await _picture(want, "title", null)
		main.open_settings("graphics")
		await _picture(want, "settings", main.settings_screen)
		main.close_settings()
		main.open_report()
		while main.report_screen._text == "":
			await process_frame
		main.report_screen.typed.text = "it froze as I fell off the tower"
		main.report_screen._write_typed()
		await _picture(want, "window", main.report_screen)
		main.report_screen.saved = "C:/x/Desktop/HalosAndHorns report 2026-12-27 08-00.txt"
		main.report_screen._tell_saved()
		await _picture(want, "saved", main.report_screen)
		main.close_report()
		await process_frame
		# the paused menu with every button it can have (no round: that would take the mouse)
		main.menu_panel.visible = false
		main._report_line.visible = false
		for b in [main._back_to_editor, main._switch_side, main._players_button, main._stop_round_button]:
			b.visible = true
		main.pause_panel.visible = true
		await _picture(want, "paused", null)
		main.pause_panel.visible = false
		main.menu_panel.visible = true
	OS.kill(OS.get_process_id())


func _picture(size: String, what: String, screen: Control) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s_%s_%s.png" % [_arg("out", "report"), size, what])
	print("%s %s: %s" % [size, what, Settings.overflow(screen) if screen != null else "drawn"])
