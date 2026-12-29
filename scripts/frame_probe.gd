# Opt-in timing of the loading screens (Dec 20, Ted's RL #5: "it's jittery"). Off unless HH_FRAME_LOG=1 is set.
# Long main-thread work is marked with `FrameProbe.note("what")`; the loading screen calls `frame()` once a frame. At the
# end (`report()`, when a loading screen goes) it prints the longest frames, each with the longest piece of marked work
# in it, and the longest pieces of work overall (headless runs have no real frames, so those are what count there).
#   HH_FRAME_LOG=1 godot ...      (then look for "frames:" in the log)
# Always on: which parts of this picture took LONG_US or more (`long`), and Steam's share (`steam_us`). standstill.gd says them
# in the log when the game stood still, and starts them afresh with every picture.
# HH_QUIT_AT=<seconds> as well: the game closes itself, properly, that long after the first loading screen has gone.
# (No class_name: use it through `const FrameProbe = preload("res://scripts/frame_probe.gd")`.)
extends RefCounted

const LONG_US := 100000
static var long: Array = []        # [ms, label]
static var steam_us := 0           # how long Steam took over what steam_peer.gd asked of it

static var on := OS.get_environment("HH_FRAME_LOG") == "1"
static var _seg_label := ""
static var _seg_us := 0
static var _frame_us := 0
static var _frame_top := ""
static var _frame_top_us := 0
static var _frame_sum_us := 0
static var _frames: Array = []     # [ms, top label, top ms]
static var _segs: Array = []       # [ms, label]
static var _start_us := 0
static var _hooked := false
static var _quitting := false
static var _pipes := [0, 0, 0, 0, 0]


# Main-thread work called `what` starts now (and whatever was marked before ends).
static func note(what: String) -> void:
	var now := Time.get_ticks_usec()
	if _seg_label != "":
		var d := now - _seg_us
		if d >= LONG_US and long.size() < 100:   # (nobody empties it where there is no standstill.gd)
			long.append([d / 1000.0, _seg_label])
		if on:
			_segs.append([d / 1000.0, _seg_label])
			_frame_sum_us += d
			if d > _frame_top_us:
				_frame_top_us = d
				_frame_top = _seg_label
	_seg_label = what
	_seg_us = now


# The last node of all to be processed: what comes after it, up to drawing, is the engine's (deferred calls, what other
# threads and this one asked of the RenderingServer: new meshes, shaders to compile, pipelines to ask for).
class Last extends Node:
	func _process(_delta: float) -> void:
		load("res://scripts/frame_probe.gd").note("engine")

	# (Dec 20: the RenderingServer outlives GDScript. Still connected as the game closed, every run timed with this
	# crashed at the very end, before Godot had saved its pipeline cache: the next one began cold.)
	func _exit_tree() -> void:
		var me: GDScript = load("res://scripts/frame_probe.gd")
		RenderingServer.frame_pre_draw.disconnect(me._drawing)
		RenderingServer.frame_post_draw.disconnect(me._drawn)


static func _drawing() -> void:
	note("drawing")


static func _drawn() -> void:
	note("")


# Once a frame, from the loading screen's _process.
static func frame() -> void:
	if not on:
		return
	if not _hooked:
		_hooked = true
		var tree := Engine.get_main_loop() as SceneTree
		tree.physics_frame.connect(func(): note("physics"))
		tree.process_frame.connect(func(): note("nodes"))
		RenderingServer.frame_pre_draw.connect(_drawing)
		var end := Last.new()
		end.process_priority = 1 << 20
		end.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(end)
		RenderingServer.frame_post_draw.connect(_drawn)
	var now := Time.get_ticks_usec()
	note("")
	var pipes := pipelines()
	if _frame_us == 0:
		_start_us = now
	else:
		_frames.append([(now - _frame_us) / 1000.0, _frame_top, _frame_top_us / 1000.0, (now - _frame_us - _frame_sum_us) / 1000.0, _since(pipes, _pipes), _frames.size()])
	_frame_us = now
	_pipes = pipes
	_frame_top = ""
	_frame_top_us = 0
	_frame_sum_us = 0
	_seg_label = "the rest of the frame"
	_seg_us = now


# Graphics pipelines asked for so far: [canvas, mesh, surface, draw, specialization]. Mesh and surface ones compile in the
# background; a "draw" one was first needed as it was drawn: the frame stops for each, one after another (~90 ms cold).
static func pipelines() -> Array:
	return [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
			Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION].map(func(m): return int(Performance.get_monitor(m)))


# All of them together, every picture (standstill.gd).
static func asked_for() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)
			+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)
			+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))


static func _since(now: Array, was: Array) -> String:
	return "/".join(range(5).map(func(i): return str(now[i] - was[i])))


static func report(title: String) -> void:
	if not on or (_frames.is_empty() and _segs.is_empty()):
		return
	note("")
	var total := (_frame_us - _start_us) / 1000.0
	_frames.sort_custom(func(a, b): return a[0] > b[0])
	_segs.sort_custom(func(a, b): return a[0] > b[0])
	var over := 0
	for f in _frames:
		if f[0] > 33.4:
			over += 1
	print("frames: %s: %d frames in %.0f ms, %d over 33 ms, %d over 100 ms; first one %.0f ms after the engine began" % [title, _frames.size(), total, over,
			_frames.filter(func(f): return f[0] > 100.0).size(), _start_us / 1000.0])
	var quit_at := OS.get_environment("HH_QUIT_AT")
	if quit_at != "" and not _quitting:
		_quitting = true
		var tree := Engine.get_main_loop() as SceneTree
		tree.create_timer(float(quit_at)).timeout.connect(func(): tree.call_group("main_game", "close_game"))
	for f in _frames.slice(0, 8):
		print("frames:   %7.1f ms  (longest work in it: %s %.1f ms; unmarked %.1f ms; pipelines %s; frame %d)" % [f[0], f[1] if f[1] != "" else "-", f[2], f[3], f[4], f[5]])
	for s in _segs.slice(0, 25).filter(func(s): return s[0] > 40.0):
		print("frames:   work %7.1f ms  %s" % [s[0], s[1]])
	_frames.clear()
	_segs.clear()
	_frame_us = 0
