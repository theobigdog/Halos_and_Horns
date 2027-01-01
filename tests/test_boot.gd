# The start of the game: boot.tscn hands over to main.tscn; the loading screen begins as the boot splash's picture, its night
# turns to day with the loading, and it stays calm after a long frame.
#   godot --headless -s res://tests/test_boot.gd
extends SceneTree

const LoadingScreen = preload("res://scripts/loading_screen.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const MemoryMark = preload("res://scripts/memory_mark.gd")
const LONG := 3.0   # (seconds) one long frame
const FIRST_SCRIPTS := 20   # no more than these are read before the first picture

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	await _few_scripts()   # (first: what is read later in here stays read)
	_nothing_made()
	_memory_mark()
	_pictures()
	await _screen()
	await _night_to_dawn()
	await _in_time()
	await _soon_over()
	await _boot()
	print("%d failures" % failures)
	quit(1 if failures > 0 else 0)


# The first picture waits for all that boot.gd and the loading screen preload, and for what those do: one preload of graphics.gd in a small
# script of theirs, inside a function, had brought 130 more and 1.3 s (Dec 31). Whatever is big is read by `load` when it is needed.
func _few_scripts() -> void:
	load("res://scripts/boot.gd")
	var s := LoadingScreen.new()
	root.add_child(s)
	await process_frame
	s.free()
	var read := []
	for n in DirAccess.get_files_at("res://scripts"):
		if n.ends_with(".gd") and ResourceLoader.has_cached("res://scripts/" + n):
			read.append(n.trim_suffix(".gd"))
	check("boot" in read and "loading_screen" in read and read.size() <= FIRST_SCRIPTS,
			"few scripts are read before the first picture: %d of at most %d (%s)" % [read.size(), FIRST_SCRIPTS, ", ".join(read.slice(0, 40))])
	_read_first = read


# The game's scripts are read before the shaders brought along are on disk (boot.gd): one that made a shader as it is read would have Godot make that on the spot.
var _read_first := []

func _nothing_made() -> void:
	load("res://main.tscn")
	var made := []
	var read := 0
	for n in DirAccess.get_files_at("res://scripts"):
		if not n.ends_with(".gd") or n.trim_suffix(".gd") in _read_first or not ResourceLoader.has_cached("res://scripts/" + n):
			continue
		read += 1
		var s: GDScript = load("res://scripts/" + n)
		for line in s.source_code.split("\n"):
			if line.begins_with("static var ") and not line.get_slice("#", 0).strip_edges().ends_with(":"):   # (one with a getter is worked out when it is asked for)
				var v := line.trim_prefix("static var ").get_slice(":", 0).get_slice("=", 0).strip_edges()
				if _drawn(s.get(v), 3):
					made.append("%s %s" % [n, v])
	check(read > 100 and made.is_empty(), "no script of the game's makes a shader, a material, a mesh or a picture as it is read (%d scripts)%s" % [read, "" if made.is_empty() else ": " + ", ".join(made)])


func _drawn(v: Variant, deep: int) -> bool:
	if v is Array or v is Dictionary:
		return deep > 0 and (v if v is Array else v.values()).any(func(x): return _drawn(x, deep - 1))
	return v is Shader or v is Material or v is Mesh or v is Texture2D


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

	# (embers and little pitchforks go up behind the demon, here and on the title screen, which every menu page lies over)
	var title: CanvasLayer = load("res://scripts/title_screen.gd").new()
	root.add_child(title)
	var there: Array = title.find_children("*", "Control", true, false).filter(func(n): return n is TitleArt.Motes)
	check(there.size() == 1, "the title screen has them too")
	for of in [["loading screen", motes], ["title screen", there[0] if there.size() == 1 else motes]]:
		var up: Array = of[1]._p.filter(func(p): return p[4] == 1)
		var forks: int = up.filter(func(p): return TitleArt.Motes.is_fork(p)).size()
		check(forks >= up.size() * 0.25 and forks <= up.size() * 0.75, "the %s: pitchforks and embers, a good part of each (%d of %d)" % [of[0], forks, up.size()])
		check(not of[1]._p.any(func(p): return p[4] == 0 and TitleArt.Motes.is_fork(p)), "...and no falling halo is one")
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


# As the game starts, the sun is up when the menu is there: nobody waits for it any more.
func _in_time() -> void:
	LoadingScreen.took_file = "user://start_took_test.txt"
	DirAccess.remove_absolute(LoadingScreen.took_file)
	check(LoadingScreen.last_took() == 0.0, "how long the very first start takes, nobody knows")
	for took in [1.2, 4.0, 1.9]:
		var s := LoadingScreen.new()
		s._t = took
		s.note_took()
		s.free()
	check(is_equal_approx(LoadingScreen.last_took(), 1.9), "of the last two starts the quicker one counts (%.2f s)" % LoadingScreen.last_took())
	DirAccess.remove_absolute(LoadingScreen.took_file)
	for due: float in [1.2, 1.9, 5.0]:
		var s: CanvasLayer = await _made()
		s.due = due
		s.step(0.5, "scripts")
		var was := 0.0
		var most := 0.0
		var began := 0.0
		for i in int(due * 60.0):
			s._process(1.0 / 60.0)
			most = maxf(most, s._dawn - was)
			was = s._dawn
			if began == 0.0 and was > 0.0:
				began = s._t
		check(s._bar.filled > 0.8 and s._bar.filled < 1.0, "...the bar is nearly full then (%.2f)" % s._bar.filled)
		check(began >= LoadingScreen.EVENING and began > due - 1.8 and was > 0.8 and most < 1.0 / 60.0 / LoadingScreen.DAWN_QUICK + 0.0001, "a start of %.1f s: night till %.2f s, and the sun is up (%.2f) as the menu comes" % [due, began, was])
		s.finish()
		var waited := 0
		while s._fade == 0.0 and waited < 600:
			s._process(1.0 / 60.0)
			waited += 1
		check(waited <= 18, "...which waits %.2f s for the rest" % (waited / 60.0))
		s.free()
	var q: CanvasLayer = await _made()
	q.due = 0.7
	q.step(0.5, "scripts")
	for i in 42:
		q._process(1.0 / 60.0)
	q.finish()
	var half := -1.0   # when the screen began to fade
	var up := -1.0     # how far it had faded as the sun was up
	var all := 0
	while not q.is_queued_for_deletion() and all < 600:
		all += 1
		q._process(1.0 / 60.0)
		if half < 0.0 and q._fade > 0.0:
			half = all / 60.0
		if up < 0.0 and q._dawn >= 1.0:
			up = q._fade
	check(half > 0.0 and half <= 0.25 and up > 0.2 and up < 0.9 and all <= 50, "a start of 0.7 s is shorter than the sunrise: the screen fades after %.2f s, the sun is up when %.0f %% of it is gone, and all is gone after %.2f s" % [half, up * 100.0, all / 60.0])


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
	var its := FileAccess.get_file_as_string("res://scripts/boot.gd")
	check(its.contains("_reader.start(func() -> void: _game = load(GAME))") and not its.contains("ResourceLoader.load_threaded_request("),
			"a thread of the game's own reads its scripts, not one of the engine's pool (why: there)")
