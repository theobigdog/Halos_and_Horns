# Says in the log when the game stood still for STOOD seconds or more, and what it was busy with: every time, in every kind
# of game ("[still] ...", report_scrub.gd has its row). A child of main.gd.
#
# A picture is measured from one process_frame to the next, in the parts frame_probe.gd marks as they begin:
#   nodes      the scripts of everything in the scene
#   engine     what they left for later, up to drawing
#   drawing    the graphics driver and card (without a window it counts as "engine")
#   physics
#   messages   what the others' games sent: read, and acted on (room_peer.gd)
#   between two pictures   nothing of the game ran: Windows held it up (the window's own menu open, the PC asleep)
# and whatever long work marks itself there (a map's pieces, a skin). Apart from those: how long Steam took over what it was asked
# (steam_peer.gd), how many pipelines were asked for, whether Godot saved its cache of them, and what was last said with `did`.
extends Node

const FrameProbe = preload("res://scripts/frame_probe.gd")
const STOOD := 3.0               # s
const JUST := 3.0                # s: what `did` was told so long before it is worth saying
const PARTS := 4                 # so many of a picture's longest parts are named
const STEAM_MS := 100.0          # (Steam is named from so much on)

# (these are only ever set by tests)
var stood := STOOD
var said: Array[String] = []     # every line so far

var main: Node
var _windowed := DisplayServer.get_name() != "headless"
var _began := 0                  # when this picture began (usec)
var _pipes := 0                  # pipelines asked for till then
static var _did := ""
static var _did_at := 0          # (usec)


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1 << 20   # (the last of all nodes)


# Something that may hold the game up is about to be done.
static func did(what: String) -> void:
	_did = what
	_did_at = Time.get_ticks_usec()


func _enter_tree() -> void:
	get_tree().physics_frame.connect(_physics)
	get_tree().process_frame.connect(_picture)
	if _windowed:
		RenderingServer.frame_pre_draw.connect(_drawing)
		RenderingServer.frame_post_draw.connect(_drawn)


# (The RenderingServer outlives GDScript: still connected as the game closes, it crashes. frame_probe.gd)
func _exit_tree() -> void:
	get_tree().physics_frame.disconnect(_physics)
	get_tree().process_frame.disconnect(_picture)
	if _windowed:
		RenderingServer.frame_pre_draw.disconnect(_drawing)
		RenderingServer.frame_post_draw.disconnect(_drawn)
	FrameProbe.note("")


func _physics() -> void:
	FrameProbe.note("physics")


func _process(_delta: float) -> void:
	FrameProbe.note("engine")


func _drawing() -> void:
	FrameProbe.note("drawing")


func _drawn() -> void:
	FrameProbe.note("between two pictures")


func _picture() -> void:
	FrameProbe.note("nodes")
	var now := Time.get_ticks_usec()
	var pipes := FrameProbe.asked_for() if _windowed else 0
	if _began > 0 and now - _began >= stood * 1e6:
		_say((now - _began) / 1000.0, pipes - _pipes)
	_began = now
	_pipes = pipes
	FrameProbe.long.clear()
	FrameProbe.steam_us = 0


func _say(ms: float, pipes: int) -> void:
	var parts := {}
	var known := 0.0
	for p: Array in FrameProbe.long:
		parts[p[1]] = parts.get(p[1], 0.0) + p[0]
		known += p[0]
	if ms - known >= FrameProbe.LONG_US / 1000.0:
		parts["the rest"] = ms - known
	var names := parts.keys()
	names.sort_custom(func(a, b): return parts[a] > parts[b])
	var words := PackedStringArray(names.slice(0, PARTS).map(func(n): return "%s %.1f s" % [n, parts[n] / 1000.0]))
	if FrameProbe.steam_us >= STEAM_MS * 1000.0:
		words.append("(of it Steam %.1f s)" % (FrameProbe.steam_us / 1e6))
	if pipes > 0:
		words.append("%d pipelines asked for" % pipes)
	if _windowed and preload("res://scripts/cache_guard.gd").saved_within(ms / 1000.0 + 1.0):
		words.append("their cache saved")
	if _windowed and get_window().mode == Window.MODE_MINIMIZED:
		words.append("minimized")
	elif _windowed and not get_window().has_focus():
		words.append("another window in front")
	if _did_at > 0 and _did_at >= _began - JUST * 1e6:
		words.append("just before: %s" % _did)
	var line := "%.1f s, %s: %s" % [ms / 1000.0, main.report.where() if main != null else "?", ", ".join(words)]
	said.append(line)
	push_warning("[still] " + line)
