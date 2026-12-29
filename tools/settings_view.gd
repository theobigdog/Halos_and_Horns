# Pictures of Settings & Controls and "Save a report" as the real game shows them, hidden and with invented names (menu_view.gd's way):
#   powershell -File tools/render_hidden.ps1 -s res://tools/settings_view.gd -- --out=<folder> [--size=3440x1440] [--text=150] [--only=graphics,demon+wait,report]
#   --only: pages of settings_pages.gd, "report" (the window's page, with an invented log), "saved"
#   behind a page: "+wait" a key waiting for its press, "+ask" a key that is in use, "+changed" some keys changed and one lost,
#   "+down" scrolled to the end, "+update" a newer version is out, "+esc" from a paused round, "+lobby" from the lobby, "+creative" over the map editor
# Each prints what menus.overflow() finds.
extends "res://tools/menu_view.gd"

const Keybinds = preload("res://scripts/keybinds.gd")
const LOG := "Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org\nVulkan 1.4.341 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 Laptop GPU\n\nboot: scripts read in 912 ms\nboot: start at 0 ms (the engine started 4133 ms before)\nboot: ready at 9167 ms\n[game] version 0.21.0 on Windows\n[net] map: Battleground (2.1 s)\n[net] rules: Standard rules\n[net] outfits for 4 players\n[xp] +150 XP (Round 100, Win 50)\n"


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			DirAccess.make_dir_recursive_absolute(a.trim_prefix("--out="))
	await super()


func _show(what: String, names: Array) -> void:
	Keybinds.setup({})
	var page := what.get_slice("+", 0)
	if not page in ["report", "saved"] and not load("res://scripts/settings_pages.gd").PAGES.has(page):
		await super._show(what, names)
		return
	if "+esc" in what:
		await super._show("esc", names)
	elif "+lobby" in what:
		await super._show("lobby_host", names)
	elif "+creative" in what:
		_menu()
		main.open_editor()
		await _wait(4.0)
	else:
		_menu()
	if page in ["report", "saved"]:
		await _report(page)
		return
	if "+creative" in what:
		main.open_settings_from_editor()
	else:
		main.open_settings()
	var s = main.menu_pages["settings"]
	s.go(page)
	var first: String = s._page_keys(page)[0] if not s._page_keys(page).is_empty() else ""
	if "+wait" in what:
		s.bind_key(first)
	elif "+ask" in what:
		s._pressed_for(first, Keybinds.code_for("jump") if first != "jump" else Keybinds.code_for("sneak"))
	elif "+changed" in what:
		Keybinds.bind(first, "key:%d" % KEY_V)
		Keybinds.bind(s._page_keys(page)[1], "")
		s.refresh()
	elif "+update" in what:
		main.updater.latest = "9.9.9"
		main.updater.signed = true
		main.updater._show("available", "Update to version 9.9.9")
	if "+down" in what:
		await _wait(0.3)
		var bar: ScrollContainer = main.menus.find_child("Keep_settings_" + page, true, false)
		bar.scroll_vertical = 99999


func _report(which: String) -> void:
	const DIR := "user://settings_view"
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(DIR.path_join("godot.log"), FileAccess.WRITE)
	f.store_string(LOG + "WARNING: [relay] this game stood still for 3.4 s (the line to the relay was kept going)\n".repeat(4))
	f.close()
	main.report.log_path = DIR + "/godot.log"
	main.open_report()
	var r = main.menu_pages["report"]
	while r._text == "":
		await process_frame
	r.typed.text = "it froze as I fell off the tower"
	r.typed.text_changed.emit(r.typed.text)
	if which == "saved":
		r.saved = "C:/x/Desktop/HalosAndHorns report 2026-12-27 08-00.txt"
	main.menus.redraw()


func _shot(what: String) -> void:
	await super(what.replace("+", "_"))
	var bad: String = main.menus.overflow()
	print("   %s" % ("all fits" if bad == "" else "DOESN'T FIT: " + bad))
