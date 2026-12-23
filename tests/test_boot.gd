# The start of the game: boot.tscn hands over to main.tscn, and the loading screen stays calm after a long frame.
#   godot --headless -s res://tests/test_boot.gd
extends SceneTree

const LoadingScreen = preload("res://scripts/loading_screen.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const LONG := 3.0   # (seconds) one long frame

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	await _screen()
	await _boot()
	print("%d failures" % failures)
	quit(1 if failures > 0 else 0)


func _screen() -> void:
	var s := LoadingScreen.new()
	root.add_child(s)
	await process_frame
	s.set_process(false)
	var motes: TitleArt.Motes = s.find_children("*", "Control", true, false).filter(func(c): return c is TitleArt.Motes)[0]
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
