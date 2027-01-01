# The first scene (boot.tscn). Reading the game's scripts takes about 5 seconds, and with main.tscn as the first scene
# all of it happened before our first line ran: the loading screen stood still until it was over. This one needs only
# the loading screen: it is up on the first frame and keeps moving while a thread reads main.tscn, which then takes it over.
# Headless (the tests, the bots) reads it at once and shows nothing.
extends Node

const LoadingScreen = preload("res://scripts/loading_screen.gd")
const FrameProbe = preload("res://scripts/frame_probe.gd")
const ShaderAhead = preload("res://scripts/shader_ahead.gd")   # (last round's shaders, made while the scripts are being read)
const FinishedAhead = preload("res://scripts/finished_ahead.gd")   # (the last start's map: its finished pieces read, and what is in them made)
const MemoryMark = preload("res://scripts/memory_mark.gd")   # (Linux: out of memory, the game goes before anything else that is open)
const ShaderPack = preload("res://scripts/shader_pack.gd")   # (the shaders that come ready made with the game: a first start only has to write them out)
const PieceCopies = preload("res://scripts/piece_copies.gd")   # (after an update: copies of the game that make the map's pieces side by side)
const GAME := "res://main.tscn"

var _screen: CanvasLayer
var _asked := false     # a thread is at the game's scripts, or through with them
var _closing := false   # the window's X, pressed before the game was there to close


func _ready() -> void:
	if MemoryMark.go_first():   # (before anything that takes memory)
		print("boot: if this PC runs out of memory, the game is closed first")
	if PieceCopies.is_copy():
		PieceCopies.work()   # (this is one of them: it never comes back)
		return
	if DisplayServer.get_name() == "headless":
		_start.call_deferred(load(GAME))
		return
	PieceCopies.start()   # (first of all: what they make is what the first visit to somebody's own map waits for)
	get_tree().set_auto_accept_quit(false)
	_screen = LoadingScreen.new()
	# The game's scripts take longest of all: a thread has them before there is even a picture, and everything below goes on beside it (Dec 31; they used to
	# wait for the first two frames and for the first of the shaders brought along). So no script may make a shader as it is read: made before its file
	# is on disk, Godot would work it out on the spot. None does (materials are made when somebody first wants one).
	var t := Time.get_ticks_msec()
	_asked = ResourceLoader.load_threaded_request(GAME) == OK
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)   # (project.godot has it off: why, is there)
	_screen.due = LoadingScreen.last_took()
	add_child(_screen)
	_screen.step(0.5, "scripts")
	set_process(false)   # (not before the first picture: that would come later for it)
	await get_tree().process_frame
	await get_tree().process_frame
	set_process(true)
	await ShaderPack.start(get_tree())   # (before anything asks for one)
	ShaderAhead.start()
	FinishedAhead.start()
	while _reading():
		await get_tree().process_frame
	set_process(false)
	FrameProbe.note("the game's scene")
	var game: PackedScene = ResourceLoader.load_threaded_get(GAME) if _asked else null
	print("boot: scripts read in %d ms" % (Time.get_ticks_msec() - t))
	_start(game if game != null else load(GAME))


func _reading() -> bool:
	return _asked and ResourceLoader.load_threaded_get_status(GAME) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


# What makes a mesh or a picture as it is read may wait for an answer from this thread, which by itself looks once a frame (off_main.gd has the numbers).
func _process(_delta: float) -> void:
	var until := Time.get_ticks_usec() + 8000
	while _reading() and Time.get_ticks_usec() < until:
		RenderingServer.force_sync()
		OS.delay_usec(200)


func _start(game: PackedScene) -> void:
	var main := game.instantiate()
	if _screen != null:
		main.loading = _screen
		_screen.gone.connect(queue_free)
		if _closing:
			main.boot_done.connect(main.close_game)
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	if _screen == null:
		queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _screen != null and get_tree().current_scene == self:
		_closing = true
		get_window().mode = Window.MODE_MINIMIZED
