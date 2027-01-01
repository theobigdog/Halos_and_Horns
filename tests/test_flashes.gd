# The warning about flashing light (flash_warning.gd) and "Softer flashes" (soft_flashes.gd).
#   godot --headless --fixed-fps 60 -s res://tests/test_flashes.gd
# The window comes with the menu, once, is remembered, and the Tutorial's question comes after it; the loading screen has the lines only when
# the game starts; and softened, things are less bright, but a blinded screen hides as much for as long.
extends SceneTree

const SoftFlashes = preload("res://scripts/soft_flashes.gd")
const FlashWarning = preload("res://scripts/flash_warning.gd")
const LoadingScreen = preload("res://scripts/loading_screen.gd")
const BlindPowder = preload("res://scripts/blind_powder.gd")
const DemonBlast = preload("res://scripts/demon_blast.gd")
const Effects = preload("res://scripts/effects.gd")
const Skills = preload("res://scripts/skills.gd")
const Neon = preload("res://scripts/neon_signs.gd")
const Finished = preload("res://scripts/finished_pieces.gd")
const Writer = preload("res://scripts/finished_writer.gd")

var main
var m
var failures := 0


# (the game with somebody at it, when this says so: without a window it always takes itself for a test)
class Played extends "res://scripts/main.gd":
	var by_hand := false

	func _map_can_wait() -> bool:
		return by_hand


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.set_script(Played)
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		root.push_input(e)
	await frames(2)


func saved(section: String, key: String) -> Variant:
	var f := ConfigFile.new()
	f.load(main.SETTINGS_PATH)
	return f.get_value(section, key) if f.has_section_key(section, key) else null


func _run() -> void:
	while not main.booted:
		await process_frame
	m = main.menus
	root.size = Vector2i(1920, 1080)
	await frames(3)
	await _once()
	await _with_the_menu()
	await _fits()
	await _loading()
	await _blinded()
	await _blast()
	_star()
	await _neon()
	SoftFlashes.put(false)
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- the window

func _once() -> void:
	check(m.windows.is_empty() and not main._warned, "no warning in a test or a tool")
	check(not SoftFlashes.on, "the switch is off to begin with")
	main._offer_due = true
	main._first_words()   # (what main._finish_loading does for somebody who plays)
	await frames(2)
	var words: String = m.words()
	check(m.windows.size() == 1 and m.windows[0]["title"] == FlashWarning.HEAD and words.contains(FlashWarning.WHAT) and words.contains(FlashWarning.CARE), "a first start: the warning, and only that")
	var flip: Button = m.windows[0]["node"].find_children("*", "Button", true, false).filter(func(b): return b.toggle_mode)[0]
	check(not flip.button_pressed and words.contains("Softer flashes"), "...with the switch in it, off")
	flip.button_pressed = true
	check(main.setting("soft_flashes") == true and SoftFlashes.on, "...which counts at once")
	root.size = Vector2i(1600, 900)   # (the window is made anew)
	await frames(4)
	flip = m.windows[0]["node"].find_children("*", "Button", true, false).filter(func(b): return b.toggle_mode)[0]
	check(m.windows.size() == 1 and flip.button_pressed, "...and stays as it was put when the game's window changes")
	root.size = Vector2i(1920, 1080)
	await frames(4)
	check(saved("tutorial", "warned") != true, "not read yet: it would come again")
	check(m.press("Got it"), "Got it")
	await frames(2)
	check(saved("tutorial", "warned") == true and saved("options", "soft_flashes") == true, "...is remembered, and the switch with it")
	check(m.windows.size() == 1 and m.button("Show me") != null and main._offer_due, "...and then the Tutorial asks")
	m.press("Later")
	await frames(2)
	check(m.windows.is_empty() and m.at("main") and saved("tutorial", "offer") == false, "...once")
	main._first_words()
	check(m.windows.is_empty(), "the next start says nothing")
	main._warned = false
	SoftFlashes.put(false)
	main._load_settings()
	check(main._warned and SoftFlashes.on, "both come back out of the settings file")
	# somebody who has played before there was a warning: their file knows nothing of it
	main._settings.erase_section_key("tutorial", "warned")
	main._settings.erase_section_key("options", "soft_flashes")
	main.SafeFile.save_config(main._settings, main.SETTINGS_PATH)
	main._load_settings()
	check(not main._warned and not SoftFlashes.on and not main._offer_due, "an older settings file: not warned yet, the switch off")
	main._first_words()
	await frames(2)
	check(m.windows.size() == 1 and m.windows[0]["title"] == FlashWarning.HEAD, "...so they see it once too")
	await press(KEY_ESCAPE)
	check(m.windows.is_empty() and m.at("main") and main._warned and saved("tutorial", "warned") == true and saved("options", "soft_flashes") == false, "Esc is as good as Got it, and nothing else is asked")
	main._warned = false
	main.start_practice()
	await frames(3)
	main._first_words()
	check(m.windows.is_empty() and not main._warned, "never over a round")
	main._show_menu("")
	await frames(3)


func _warns() -> bool:
	return m.windows.size() == 1 and m.windows[0]["title"] == FlashWarning.HEAD


# The end of a brand-new player's start (main._finish_loading): the title's 3D set takes another 13 to 15 s there, and the window used to come after it.
func _with_the_menu() -> void:
	main._warned = false
	main._offer_due = false
	main._map_may_in = false
	main.FirstDraw.bare = true
	var title: CanvasLayer = main.TitleScreen.new()
	title.main = main
	root.add_child(title)
	main.title_screen = title
	LoadingScreen.took_file = "user://start_took_test.txt"
	var screen := LoadingScreen.new()
	root.add_child(screen)
	await frames(2)
	main.loading = screen
	main.by_hand = true
	main._finish_loading()
	main.by_hand = false
	check(_warns() and screen._fade == 0.0 and not title.built(), "a new player's warning is there with the menu, under the loading screen and long before the title's set: nobody can press anything sooner")
	m.press("Got it")
	var till := Time.get_ticks_msec() + 20000
	while is_instance_valid(screen) and Time.get_ticks_msec() < till:
		await process_frame
	await frames(5)
	check(not is_instance_valid(screen) and not main._map_may_in and m.windows.is_empty(), "...while the map still waits for that set")
	title._built = true
	await frames(5)
	check(main._map_may_in and m.windows.is_empty(), "...and comes after it, and nothing is said twice")
	main.title_screen = null
	title.free()
	main.FirstDraw.bare = false
	DirAccess.remove_absolute(LoadingScreen.took_file)
	# somebody who got into a game without having read it
	for message in ["", "The host has left."]:
		main._warned = false
		main.start_practice()
		await frames(3)
		main.by_hand = true
		main._show_menu(message)
		main.by_hand = false
		if message != "":
			check(m.windows.size() == 1 and m.windows[0]["title"] == "Back in the Menu", "back in the menu, why one is back is said first")
			m.press("All right")
		check(_warns(), "...and then the warning" if message != "" else "whoever got into a game without having read it gets it back in the menu")
		m.press("Got it")
		await frames(2)
	main.start_practice()
	await frames(3)
	main.by_hand = true
	main._show_menu("")
	main.by_hand = false
	check(m.windows.is_empty(), "...once")
	await frames(3)


func _fits() -> void:
	for how in [[Vector2i(1280, 720), 1.0], [Vector2i(1280, 720), 1.5], [Vector2i(3440, 1440), 1.0]]:
		root.size = how[0]
		main.set_ui_scale(how[1])
		await frames(3)
		main._warned = false
		main._warn_of_flashes()
		await frames(3)
		check(m.windows.size() == 1 and m.overflow() == "" and m.button("Got it") != null, "all of it fits %s with letters of %d %% %s" % [how[0], roundi(how[1] * 100.0), m.overflow()])
		m.press("Got it")
		await frames(2)
	main.set_ui_scale(1.0)
	root.size = Vector2i(1920, 1080)
	await frames(2)


# ---------------------------------------------------------------- the loading screen

func _loading() -> void:
	var s := LoadingScreen.new()   # (as main.gd puts one up while a map is made)
	root.add_child(s)
	await frames(2)
	check(s._warning == null, "a loading screen on the way into a map has no warning")
	s.free()
	s = LoadingScreen.new()
	s.warns = true
	root.add_child(s)
	await frames(2)
	var lines: Array = s._warning._lines
	check(lines.map(func(l): return l.text) == [FlashWarning.HEAD, FlashWarning.WHAT, FlashWarning.CARE], "the one at the start has the three lines")
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = size
		await frames(2)
		var bad := []
		for l: Label in lines:
			var px: int = l.get_theme_font_size("font_size")
			var wide: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			if wide > s._back.size.x or l.position.y + l.size.y > s._back.size.y * 0.925 or px < 11 or l.size.x < s._back.size.x - 1.0:   # (the bar's own words start there)
				bad.append("%s: %d px, %.0f wide, down to %.0f" % [l.text.left(12), px, wide, l.position.y + l.size.y])
		check(bad.is_empty(), "...across the screen, over the bar, at %s %s" % [size, bad])
	s.free()
	root.size = Vector2i(1920, 1080)
	var who := []
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and FileAccess.get_file_as_string("res://scripts/" + f).contains(".warns = true"):
			who.append(f)
	check(who == ["boot.gd"], "only the start of the game asks for them %s" % [who])
	await frames(2)


# ---------------------------------------------------------------- Blinding Powder

# How white and how gray the screen gets, frame by frame, till the angel sees again.
func _course(on: bool) -> Array:
	SoftFlashes.put(on)
	var p = main.player
	p.blinded = 0.0
	p.blind(Skills.blind_hold(), Skills.blind_fade())
	var out := []
	for i in 1200:
		await process_frame
		if not main.white_rect.visible:
			break
		var mat := main.white_rect.material as ShaderMaterial
		var over: ColorRect = main.white_rect.get_node("Softer")
		out.append([mat.get_shader_parameter("white"), mat.get_shader_parameter("grey"), over.color.a if over.visible else 0.0, over.size == main.white_rect.size and over.color.r == 0.0])
	return out


func _blinded() -> void:
	main.role = "angel"
	main.start_practice()
	await frames(3)
	main._start_hunting()
	await frames(3)
	var white: Array = await _course(false)
	var gray: Array = await _course(true)
	check(white.size() > 60 and absi(white.size() - gray.size()) <= 1, "softened, it lasts as long (%d and %d frames)" % [white.size(), gray.size()])
	var n := mini(white.size(), gray.size())
	var off := 0.0
	var shows := 0.0
	var bright := 0.0
	var odd := 0
	for i in n:
		off = maxf(off, maxf(absf(white[i][0] - gray[i][0]), absf(white[i][1] - gray[i][1])))
		# a dot of the world that is `c` bright comes through as c * (1 - white) + white, times what the gray leaves of it. So the
		# step from the darkest dot to the lightest, as a share of the lightest:
		var left: float = 1.0 - gray[i][2]
		var before: float = 1.0 - white[i][0]
		var now: float = ((1.0 - gray[i][0]) * left) / maxf(left, 0.001)
		shows = maxf(shows, now - before)
		bright = maxf(bright, (gray[i][0]) * left)
		odd += int(not gray[i][3] or absf(gray[i][2] - gray[i][0] * (1.0 - SoftFlashes.GRAY)) > 0.001)
	check(off < 0.02 and white[0][0] >= 1.0 and gray[0][0] >= 1.0, "...is as thick at every moment (%.3f apart at most), and nothing is to be seen at first" % off)
	check(shows < 0.02 and odd == 0, "...nothing shows through it that the white would hide, and it covers the whole screen")
	check(bright <= SoftFlashes.GRAY + 0.05 and white.all(func(e): return e[2] == 0.0), "...but it is gray, never lighter than %.2f; with the switch off it is as white as it was" % bright)
	check(not FileAccess.get_file_as_string("res://scripts/net_game.gd").contains("soft_flashes"), "nobody else is told of the switch")
	SoftFlashes.put(false)
	# a hit, and standing in fire
	var red := []
	for on in [false, true]:
		SoftFlashes.put(on)
		main._hurt_time = 0.25
		await process_frame
		red.append(main.hurt_rect.color.a)
		main._hurt_time = 0.0
		await frames(3)
	check(red[1] > 0.05 and red[1] < red[0] * 0.5, "a hit still shows red, less than half as strong (%.2f, %.2f)" % red)


# ---------------------------------------------------------------- explosions

# How bright its light is, frame by frame (dark before it), and how many parts it is made of.
func _course_of(b: Node3D) -> Array:
	var out := [0.0]
	var parts := 0
	for i in 60:
		await process_frame
		if not is_instance_valid(b) or b.is_queued_for_deletion():
			break
		out.append(b._light.light_energy if b._light != null else 0.0)
		parts = maxi(parts, b.get_child_count())
	return [out, parts]


func _blast() -> void:
	var peak := []
	var jump := []
	var kids := []
	for on in [false, true]:
		SoftFlashes.put(on)
		var b := DemonBlast.new()
		main._fx_parent().add_child(b)
		var got: Array = await _course_of(b)
		var es: Array = got[0]
		kids.append(got[1])
		peak.append(es.max())
		var most := 0.0
		for i in range(1, es.size()):
			most = maxf(most, absf(es[i] - es[i - 1]))
		jump.append(most)
		b.free()
	check(peak[0] >= 8.5 and peak[1] > 0.5 and peak[1] < peak[0] * 0.25, "a demon's end lights up %.1f, softened %.1f" % peak)
	check(jump[1] < 0.4 and jump[0] > 5.0, "...and swells instead of going off: %.2f at most from one frame to the next, not %.2f" % [jump[1], jump[0]])
	check(kids[0] == kids[1] and kids[0] > 5, "...with everything else of it there (%d and %d parts)" % kids)
	SoftFlashes.put(true)
	check(is_zero_approx(SoftFlashes.pop(0.0)) and is_zero_approx(SoftFlashes.pop(1.0)) and SoftFlashes.pop(0.5) <= SoftFlashes.LEFT and SoftFlashes.beat(0.3) == 0.0, "whatever goes off starts and ends dark, and shakes no light")
	SoftFlashes.put(false)
	check(SoftFlashes.pop(0.0) == 1.0 and is_equal_approx(SoftFlashes.pop(0.5), 0.25) and SoftFlashes.light(6.0) == 6.0 and SoftFlashes.beat(0.3) == 0.3, "with the switch off all of it is as it was")


func _wide(mesh: Mesh) -> float:   # (its shader spreads it by UV - 0.5)
	var most := 0.0
	for uv: Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		most = maxf(most, (uv - Vector2(0.5, 0.5)).length())
	return most


func _star() -> void:
	SoftFlashes.put(false)
	var was: Mesh = Effects._quads("flash", 1, true)
	SoftFlashes.put(true)
	var now: Mesh = Effects._quads("flash", 1, true)
	check(was != now and _wide(was) > 0.7 and _wide(now) == 0.0, "the star in a hot puff is left out")
	check(now.surface_get_format(0) == was.surface_get_format(0), "...by a mesh of the same kind, so that nothing has to be made ready for it")
	SoftFlashes.put(true)
	SoftFlashes.put(false)
	check(Effects._quads("flash", 1, true) == was, "...and is back when the switch is off again")


# ---------------------------------------------------------------- neon

static func moves(n: Node3D, surface: int) -> Array:
	return Array((n.get_node("Neon") as MeshInstance3D).get_surface_override_material(surface).get_shader_parameter("ganim"))


func _neon() -> void:
	SoftFlashes.put(false)
	var a := Neon.make("neon_sign", 0)
	var as_made := [moves(a, 0), moves(a, 1)]
	check(as_made[1].any(func(v): return v.x == 2.0) and as_made[1].any(func(v): return v.x == 1.0), "a sign with a tube that flickers and two that take turns")
	await frames(2)
	check([moves(a, 0), moves(a, 1)] == as_made, "...as it is made, with the switch off")
	SoftFlashes.put(true)
	var calm := [moves(a, 0), moves(a, 1)]
	check(calm.all(func(s): return not s.any(func(v): return v.x == 2.0)), "...softened, none flickers, nor does its light on the metal")
	var turns := range(12).filter(func(i): return as_made[1][i].x == 1.0)
	check(turns.all(func(i): return calm[1][i].x == 1.0 and is_equal_approx(calm[1][i].y, as_made[1][i].y * SoftFlashes.SLOWER) and calm[1][i].z == as_made[1][i].z), "...and those that take turns still do, half as often")
	var b := Neon.make("neon_blade", 3)   # (one that is put up later)
	check(moves(b, 1).any(func(v): return v.x == 2.0), "a sign that is put up later comes as it always did")
	await frames(2)
	check(not moves(b, 1).any(func(v): return v.x == 2.0) and [moves(a, 0), moves(a, 1)] == calm, "...and is seen to in the next frame, the others only once")
	SoftFlashes.put(false)
	check([moves(a, 0), moves(a, 1)] == as_made and moves(b, 1).any(func(v): return v.x == 2.0), "the switch off: all as they were made")
	var quick := []   # (no look of any kind keeps a flicker, or goes on and off faster than every 3 s)
	SoftFlashes.put(true)
	for kind: String in Neon.KINDS:
		for look in Neon.LOOKS[kind].size():
			var s := Neon.make(kind, look)
			SoftFlashes.tick()
			for v: Vector4 in moves(s, 1):
				if v.x == 2.0 or v.x == 1.0 and v.y < 3.0:
					quick.append([kind, look, v])
			s.free()
	check(quick.is_empty(), "no sign there is flickers or blinks quickly then %s" % [quick])
	# A sign that comes with the game or off the player's disk (finished_pieces.gd) has materials of its own, and its script was never read.
	SoftFlashes.put(false)
	var data = Writer.write(func(): return Neon.make("neon_sign", 0))
	var got := {}   # (materials of its own, as in a game that hasn't built one itself)
	var c: Node3D = Finished.read(data, got) if data != null else null
	check(c != null and moves(c, 1) == as_made[1], "a sign off the disk moves as the one it was written from")
	if c != null:
		SoftFlashes.put(true)
		check([moves(c, 0), moves(c, 1)] == calm, "...and with the switch on it is as calm")
		var later := {}
		var d: Node3D = Finished.read(Writer.write(func(): return Neon.make("neon_blade", 3)), later)
		await frames(2)
		check(not moves(d, 1).any(func(v): return v.x == 2.0), "...one that comes later too")
		SoftFlashes.put(false)
		check([moves(c, 0), moves(c, 1)] == as_made and moves(d, 1).any(func(v): return v.x == 2.0), "...and with it off again both are as they were")
		c.free()
		d.free()
	a.free()
	b.free()
