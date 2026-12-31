# The start of the game: boot.tscn hands over to main.tscn; the loading screen begins as the boot splash's picture, its night
# turns to day with the loading, and it stays calm after a long frame.
#   godot --headless -s res://tests/test_boot.gd
extends SceneTree

const LoadingScreen = preload("res://scripts/loading_screen.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const MemoryMark = preload("res://scripts/memory_mark.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const LONG := 3.0   # (seconds) one long frame

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	_memory_mark()
	_pictures()
	await _screen()
	await _night_to_dawn()
	await _soon_over()
	await _first_start()
	await _boot()
	print("%d failures" % failures)
	quit(1 if failures > 0 else 0)


# The first start's count of shaders (main._prepare_graphics, on our own engine only).
func _first_start() -> void:
	check(FirstDraw.can_ask() == RenderingServer.has_method("get_scene_pipelines_compiled"), "the shaders are made at the first start where the engine can (%s)" % FirstDraw.can_ask())
	var s := LoadingScreen.new()
	root.add_child(s)
	await process_frame
	s.step(0.97, "title", 1.0)
	s.shaders(0, 10800)
	check(s._bar.title != "" and s._bar.caption == "0 of 10,800 shaders" and s._bar.filled == 0.0, "it says what it does, and the bar starts over (%s)" % s._bar.caption)
	s.shaders(1200, 10800)
	check(s._bar.caption == "0 of 10,800 shaders", "the number doesn't change with every frame")
	s._t += LoadingScreen.TELL_EVERY
	s.shaders(1234, 10800)
	check(s._bar.caption == "1,234 of 10,800 shaders", "...but twice a second (%s)" % s._bar.caption)
	s.shaders(999, 12000)
	check(is_equal_approx(s._from, 1234.0 / 10800.0), "the bar never goes back, when more are found")
	s.shaders(12000, 12000)
	check(s._bar.caption == "12,000 of 12,000 shaders" and s._from == 1.0, "and it ends full (%s)" % s._bar.caption)
	s.queue_free()
	await process_frame


# Linux ends the game before anything else when memory runs out (memory_mark.gd). A file stands in for the system's.
func _memory_mark() -> void:
	var file := "user://test_boot_mark.txt"
	DirAccess.remove_absolute(file)
	var linux := OS.get_name() == "Linux"
	check(MemoryMark.go_first() == linux, "the system takes the mark on Linux, and only there is one")
	if linux:
		check(MemoryMark._read(MemoryMark.FILE) == "1000", "...and says so")
		MemoryMark.as_before()
	MemoryMark._was = ""
	check(not MemoryMark.go_first(file) and not MemoryMark.as_before(file) and not FileAccess.file_exists(file), "where there is no such file, none is made")
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string("200\n")
	f.close()
	check(MemoryMark.go_first(file) and MemoryMark._read(file) == "1000", "the game is the first to go (%s)" % MemoryMark._read(file))
	check(MemoryMark.as_before(file) and MemoryMark._read(file) == "200", "what it starts is not (%s)" % MemoryMark._read(file))
	check(MemoryMark.go_first(file) and MemoryMark.as_before(file) and MemoryMark._read(file) == "200", "twice over, it still knows what it was started with")
	MemoryMark._was = ""
	DirAccess.remove_absolute(file)
	var src := FileAccess.get_file_as_string("res://scripts/boot.gd").replace("\r\n", "\n")
	check(src.contains("func _ready() -> void:\n\tif MemoryMark.go_first():"), "the game marks itself before it does anything else")
	var plain := []
	for n in DirAccess.get_files_at("res://scripts"):
		if n.ends_with(".gd") and n != "memory_mark.gd" and FileAccess.get_file_as_string("res://scripts/" + n).contains("OS.shell_open("):
			plain.append(n)
	check(plain.is_empty(), "no page or folder is opened past MemoryMark.open%s" % ("" if plain.is_empty() else ": " + ", ".join(plain)))


func _screen() -> void:
	var s := LoadingScreen.new()
	root.add_child(s)
	await process_frame
	s.set_process(false)
	var motes: TitleArt.Motes = s._motes
	motes.set_process(false)
	s._logo.set_process(false)

	var was: Array = motes._p.map(func(p): return p[0])
	var alive: Array = motes._p.duplicate()
	var logo_t: float = s._logo._t
	motes._process(LONG)
	s._logo._process(LONG)
	var far := 0.0
	for i in alive.size():
		far = maxf(far, (alive[i][0] as Vector2).distance_to(was[i]))
	check(far < 0.01, "after a frame of %d s no ember or halo has moved more than a hundredth of the screen (%.4f)" % [int(LONG), far])
	check(s._logo._t - logo_t <= LoadingScreen.LONGEST_STEP + 0.0001, "nor has the title's halo leapt")

	# (Dec 28: little pitchforks go up behind the demon here; the title screen, which has the same motes, keeps its embers)
	var title: CanvasLayer = load("res://scripts/title_screen.gd").new()
	root.add_child(title)
	var there: Array = title.find_children("*", "Control", true, false).filter(func(n): return n is TitleArt.Motes)
	check(motes.forks and there.size() == 1 and not there[0].forks, "pitchforks rise here, embers on the title screen")
	title.queue_free()
	s.step(0.0, "scripts", 0.5)
	var bar := 0.0
	var back := false
	for i in 600:
		s._process(1.0 / 60.0)
		back = back or s._bar.filled < bar
		bar = s._bar.filled
	check(bar > 0.4 and bar < 0.5, "a step that can't say how far it is: the bar creeps toward its end, not past it (%.2f)" % bar)
	s.step(0.2, "menus", 0.3)
	s._process(LONG)
	check(not back and s._bar.filled >= bar, "the bar never goes back")
	check(s._bar.caption == LoadingScreen.CAPTIONS["menus"], "the caption says what is going on")
	s.step(0.9, "title")
	s._process(LONG)
	check(s._bar.filled < 0.7, "a long frame doesn't make the bar leap either (%.2f)" % s._bar.filled)
	s.queue_free()
	await process_frame


# The pictures belong together, and the boot splash is the loading screen's first frame.
func _pictures() -> void:
	var pics := {}
	for n in ["splash", "splash_night", "splash_lamps", "splash_bg"]:
		pics[n] = Image.load_from_file(ProjectSettings.globalize_path("res://assets/splash/%s.png" % n))
	var size: Vector2i = pics["splash"].get_size()
	check(pics.values().all(func(i): return i.get_size() == size), "the opening pictures are all as big as each other (%s)" % size)
	check(absf(float(size.x) / size.y - TitleArt.SPLASH_ASPECT) < 0.01, "...and as wide as title_art.gd says")
	var logo := TitleArt.splash_logo(Rect2(Vector2.ZERO, size)).grow(4.0)
	var off := 0
	for x in range(0, size.x, 16):
		for y in range(0, size.y, 16):
			if not logo.has_point(Vector2(x, y)):
				var a: Color = pics["splash"].get_pixel(x, y)
				var b: Color = pics["splash_night"].get_pixel(x, y)
				off += int(maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) > 0.012)
	check(off == 0, "the boot splash is the night picture, but for the logo (%d places differ)" % off)
	check(ProjectSettings.get_setting("application/boot_splash/stretch_mode") == 3, "the engine draws it as high as the window, as splash_rect does")


func _made() -> CanvasLayer:
	var s := LoadingScreen.new()
	root.add_child(s)
	s.set_process(false)
	s._logo.set_process(false)
	var until := Time.get_ticks_msec() + 20000
	while not s._to_come.is_empty() and Time.get_ticks_msec() < until:
		await process_frame
		s._fetch()
	check(s._to_come.is_empty(), "its other two pictures are read meanwhile")
	return s


func _on(s: CanvasLayer) -> int:
	return s._lit.filter(func(l): return l >= 0.0).size()


func _night_to_dawn() -> void:
	var s: CanvasLayer = await _made()
	check(_on(s) == 0 and s._dawn == 0.0 and s._back.modulate.a == 1.0, "it begins at night, every lamp out")
	check(s._motes.modulate.a == 0.0 and s._bar.modulate.a == 0.0 and s._shade.modulate.a == 0.0, "...with nothing the boot splash hasn't got")
	check(s._logo._t == TitleArt.SPLASH_LOGO_T, "...and the logo at the moment it is baked at")
	for shape in [Vector2(3440, 1440), Vector2(1920, 1080), Vector2(1920, 1200), Vector2(1440, 1080)]:
		var pic := TitleArt.splash_rect(shape)
		var logo := TitleArt.splash_logo(pic)
		check(pic.position.y == 0.0 and pic.size.y == shape.y and pic.position.x <= 0.0 and logo.position.x >= 0.0 and logo.end.x <= shape.x,
				"a %d x %d window is filled, with all of the logo in it" % [shape.x, shape.y])

	s.step(0.32, "scripts")
	var together := 0
	var n := 0
	for i in 600:
		s._process(1.0 / 60.0)
		together = maxi(together, _on(s) - n)
		n = _on(s)
	check(together == 1 and n == 4, "the lamps come on one at a time, as far as the loading goes (%d on)" % n)
	check(s._dawn == 0.0, "no sunrise till the last of the loading")

	var most := LoadingScreen.DAWN_STEP / LoadingScreen.DAWN_TIME + 0.0001
	var was := 0.0
	var leapt := false
	var back := false
	var at := []
	for part in 5:
		s.step(lerpf(0.7, 0.97, part / 5.0), "title", 0.97)
		for i in 30:   # (one long frame in each part)
			s._process(1.0 if i == 10 else 1.0 / 60.0)
			leapt = leapt or s._dawn - was > most
			back = back or s._dawn < was
			was = s._dawn
		at.append(s._dawn)
	check(not leapt and not back, "the sun comes up without a leap after a second's stall, and never goes back")
	check(at[0] > 0.0 and at[0] < 0.25 and at[2] > 0.3 and at[2] < 0.75 and at[4] > 0.75, "...as the last of the loading goes (%s)" % str(at.map(func(d): return snappedf(d, 0.01))))

	s._dawn = 0.5
	s.finish()
	var faded := []
	var frames := 0
	var gone := [0]
	s.gone.connect(func(): gone[0] += 1)
	s._process(1.0)   # (the long frame that comes right after)
	check(s._back.modulate.a == 1.0 and gone[0] == 0, "a second's stall right after the end doesn't cut its end short")
	while gone[0] == 0 and frames < 600:
		if s._dawn < 1.0 and s._back.modulate.a < 1.0:
			faded.append(s._dawn)
		s._process(1.0 / 60.0)
		frames += 1
	check(faded.is_empty(), "it is day before the screen fades")
	check(frames >= 40 and frames <= 75, "...which takes a second at most, all of it in frames that are drawn (%d of 1/60 s)" % frames)
	await process_frame
	check(not is_instance_valid(s), "and then it is gone")


# A map that was nearly made: the screen is hardly up.
func _soon_over() -> void:
	var s: CanvasLayer = await _made()
	var gone := [0]
	s.gone.connect(func(): gone[0] += 1)
	var day := 0.0
	var frames := 0
	while gone[0] == 0 and frames < 600:
		if frames < 24:
			s.step(0.5 + frames * 0.02, "map", 0.2)
		elif frames == 24:
			s.finish()
		s._process(1.0 / 60.0)
		day = maxf(day, s._dawn)
		frames += 1
	check(day == 0.0, "a load that is over at once has no sunrise to flash through")
	check(frames - 24 <= 35, "...and the screen just fades (%d frames)" % (frames - 24))
	await process_frame

	s = await _made()
	s.finish()
	for i in 3:
		s._process(0.1)
	check(s._back.modulate.a == 1.0, "it doesn't begin to fade while frames are long")
	for i in 5:
		s._process(1.0 / 60.0)
	check(s._back.modulate.a < 1.0, "...but as soon as they are short again")
	s.queue_free()
	s = await _made()
	s.finish()
	for i in 20:
		s._process(0.1)
		if s.is_queued_for_deletion():
			break
	check(s.is_queued_for_deletion(), "...or after a moment, on a PC where they never are")
	await process_frame


func _boot() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://boot.tscn", "the game starts with boot.tscn")
	var boot: Node = load("res://boot.tscn").instantiate()
	root.add_child(boot)
	current_scene = boot
	for i in 10:
		await process_frame
	var main := root.get_node_or_null("Main")
	check(main != null and main == current_scene, "main.tscn has taken over, as /root/Main")
	check(main != null and bool(main.get("booted")) and main.get("loading") == null, "and has started, with no loading screen (headless)")
	check(not is_instance_valid(boot), "boot.tscn is gone")
