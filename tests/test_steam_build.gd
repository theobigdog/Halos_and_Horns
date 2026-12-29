# The game as Steam hands it out (the custom feature "steam", from the two "Steam" presets in export_presets.cfg): rooms are on
# Steam without being told so, nobody plays by address, and our own updater keeps out of Steam's way.
#   godot --headless -s res://tests/test_steam_build.gd
# From source nothing has that feature, so SteamApi is told. That the preset itself brings it, and that the updater then keeps
# still from the start, only a finished game shows: the release workflow looks for its "[updater] off (Steam build)".
extends SceneTree

const SteamApi = preload("res://scripts/steam_api.gd")
const Updater = preload("res://scripts/updater.gd")
const FakeSteam = preload("res://tests/fake_steam.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("HH_STEAM_PLUGIN", "")   # (this one is about a PC without the plugin)
	_presets()
	_addresses()
	check(not SteamApi.is_build() and "static var _build := OS.has_feature(\"steam\")" in FileAccess.get_file_as_string("res://scripts/steam_api.gd"),
			"the preset's feature decides which game it is, and from source it is the ordinary one")
	await _game(false)
	SteamApi._build = true
	await _game(true)
	await _updater()
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


# The menu, hosting and joining.
func _game(steam: bool) -> void:
	var who := "Steam's build" if steam else "the ordinary game"
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.booted:
		await process_frame
	check(main._steam_way == ("on" if steam else ""), "%s: rooms are on %s" % [who, "Steam, without a switch" if steam else "the relay"])
	var said := _everything(main)
	check(("Connection" in said) != steam and ("Port" in said) != steam and ("Through the relay" in said) != steam, "%s: the menu %s by address" % [who, "has no hosting" if steam else "offers hosting"])
	check("Open the gates" in said and "Join" in said and "Got a room code?" in said and said.any(func(l): return "An address works too" in l) != steam, "%s: and hosting and joining by room code%s" % [who, "" if steam else ", or by an address"])

	main.my_name = "Typed"
	main._save_settings()
	main._use_steam_name()
	check(_name_box(main).editable and main.my_name == "Typed", "%s: without Steam running the name is the one that was typed" % who)
	var world := FakeSteam.World.new()
	world.names[9001] = "Ada"
	SteamApi.steam = FakeSteam.new(world, 9001)
	main._use_steam_name()
	SteamApi.steam = null
	check(_name_box(main).editable != steam and main.my_name == ("Ada" if steam else "Typed"), "%s: with Steam running the box %s" % [who, "shows the Steam name, and can't be typed in" if steam else "is as it was"])
	check(("It comes from Steam." in _said(main.menus)) == steam, "%s: ...and %s" % [who, "says where it is from" if steam else "says nothing of Steam"])
	main._save_settings()
	check(main._settings.get_value("player", "name", "") == "Typed", "%s: ...and the name that was typed is still kept" % who)

	main.open_settings("help")
	var help := _said(main.menus)
	check(("Steam keeps the game up to date." in help) == steam and "Make one" in help, "%s: Settings %s" % [who, "says that Steam does the updating" if steam else "says nothing of Steam"])
	main.close_settings()

	if steam:
		for typed: String in ["127.0.0.1", "example.org", "KX4P", "KX4PZ1", "192.168.0.12:7777"]:
			main.join_address = typed
			main._on_join_pressed()
			check(main.net == null and main.mode == "menu" and "isn't a room code" in main.menus.said, "%s: \"%s\" is no room code, and nothing is called" % [who, typed])
		main.join_address = "  "
		main._on_join_pressed()
		check(main.net == null and main.menus.said == "Type the room code first.", "%s: nor is an empty one" % who)
		main._on_host_pressed()
		check(main.net == null and main.mode == "menu", "%s: it can't be made to host by address" % who)
		# (without the plugin Steam can't start: what the menu says shows that it was Steam that was asked)
		main._on_host_relay_pressed()
		check(main.mode == "menu" and "without its Steam files" in main.menus.said, "%s: \"Host a game\" goes to Steam" % who)
		main.join_address = "KX4PZ"
		main._on_join_pressed()
		check(main.mode == "menu" and "without its Steam files" in main.menus.said, "%s: \"Join a game\" goes to Steam" % who)
	main.queue_free()
	await process_frame
	await process_frame


# The words on all that shows in there, buttons and labels alike.
# What every page on the way to a room says, one after the other.
func _everything(main) -> Array:
	var out := []
	for id in ["main", "play", "join", "create", "custom"]:
		main.menus.open("main")
		if id != "main":
			main.menus.go(id)
		out += _said(main.menus)
	if main.menus.button("Connection").is_visible_in_tree():
		main.host_direct = true
		main.menus.press("Connection")
		out += _said(main.menus)
		main.menus.shut()
		main.host_direct = false
	main.menus.open("main")
	return out


# Your name, behind the plate.
func _name_box(main) -> LineEdit:
	main.menus.open("main")
	main.menus.go("me")
	return main.menus.find_child("MyName", true, false)


func _said(at: Control) -> Array:
	var out := []
	for c in at.find_children("*", "Control", true, false):
		if (c is Button or c is Label) and _shows(c, at):
			out.append(c.text)
	return out


func _shows(c: Control, top: Control) -> bool:
	while c != top:
		if not c.visible:
			return false
		c = c.get_parent()
	return true


func _updater() -> void:
	var u := Updater.new()
	u._testing = true   # (whatever happens here, no browser opens)
	root.add_child(u)
	for state: String in ["available", "failed"]:
		for signed: bool in [true, false]:
			u._exe = "user://steam_build_test"
			u.state = state
			u.signed = signed
			u.note = ""
			u.install()
			check(u.state == state and u.note == "" and u.get_child_count() == 0 and not FileAccess.file_exists(u._exe + ".new"),
					"its button does nothing (%s, %s)" % [state, "signed" if signed else "not signed"])
	u.state = "available"
	u._open_page()
	check(u.note == "", "and it opens no download page")
	u.queue_free()
	await process_frame


# Each Steam preset is the ordinary one of that platform, with the feature and a file of its own and nothing else changed.
func _presets() -> void:
	var p := ConfigFile.new()
	check(p.load("res://export_presets.cfg") == OK, "the export presets can be read")
	var at := {}
	for s in p.get_sections():
		if p.has_section_key(s, "name"):
			at[p.get_value(s, "name")] = s
	check(at.size() == 4, "four builds (%s)" % ", ".join(PackedStringArray(at.keys())))
	for of: String in ["Windows", "Linux"]:
		var a: String = at.get(of, "")
		var b: String = at.get(of + " Steam", "")
		check(a != "" and b != "" and p.get_value(a, "custom_features") == "" and p.get_value(b, "custom_features") == "steam", "%s: only the Steam one has the feature" % of)
		if a == "" or b == "":
			continue
		var other := []
		for part: String in ["", ".options"]:
			check(p.get_section_keys(a + part) == p.get_section_keys(b + part), "%s: both have the same settings%s" % [of, part])
			for k in p.get_section_keys(a + part):
				if p.get_value(a + part, k) != p.get_value(b + part, k, null):
					other.append(k)
		other.sort()
		check(other == ["custom_features", "export_path", "name", "runnable"], "%s: they differ in nothing else %s" % [of, other])


# What a lookup service says our address is, is shown only if it is one.
func _addresses() -> void:
	var main: GDScript = load("res://scripts/main.gd")
	for ok: String in ["203.0.113.7", " 203.0.113.7\n", "2001:db8::17"]:
		check(main._an_address(ok.to_utf8_buffer()) == ok.strip_edges(), "an address: \"%s\"" % ok.c_escape())
	for no: String in ["", "<html>", "call 203.0.113.7", "203.0.113", "203.0.113.7 203.0.113.8", "1".repeat(5000), "é"]:
		check(main._an_address(no.to_utf8_buffer()) == "", "no address: \"%s\"" % no.left(24))
