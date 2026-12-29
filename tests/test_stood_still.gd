# A game that stands still says so in its log every time, with what held it up (scripts/standstill.gd, frame_probe.gd).
#   godot --headless -s res://tests/test_stood_still.gd      (real speed: some 30 s)
extends SceneTree

const Standstill = preload("res://scripts/standstill.gd")
const FrameProbe = preload("res://scripts/frame_probe.gd")
const SteamPeer = preload("res://scripts/steam_peer.gd")
const FakeSteam = preload("res://tests/fake_steam.gd")
const Scrub = preload("res://scripts/report_scrub.gd")

var failures := 0
var watch: Node


class Place extends RefCounted:
	func where() -> String:
		return "hosting over Steam, hunting, on The Last Resort"


class Game extends Node:
	var report := Place.new()


# Holds the game up for `ms`, once.
class Busy extends Node:
	var in_nodes := 0
	var in_physics := 0
	var peer: MultiplayerPeerExtension

	func _process(_d: float) -> void:
		OS.delay_msec(in_nodes)
		in_nodes = 0
		if peer != null:
			peer._poll()

	func _physics_process(_d: float) -> void:
		OS.delay_msec(in_physics)
		in_physics = 0


class SlowSteam extends FakeSteam:
	var ms := 0

	func run_callbacks() -> void:
		OS.delay_msec(ms)
		ms = 0
		super()


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	failures += int(not ok)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var game := Game.new()
	root.add_child(game)
	var busy := Busy.new()
	game.add_child(busy)
	watch = Standstill.new()
	watch.main = game
	game.add_child(watch)
	check(watch.stood == 3.0, "three seconds and more are said (a first guess)")
	watch.stood = 0.4
	for i in 20:
		await process_frame
	watch.said.clear()

	busy.in_nodes = 900
	await _pictures()
	check(_took("nodes") >= 0.9 and _last().contains(" s, hosting over Steam, hunting, on The Last Resort: "), "how long, where, and on what: the scripts (%s)" % _last())
	busy.in_nodes = 500
	await _pictures()
	check(watch.said.size() == 2 and _took("nodes") >= 0.5, "a shorter one after it is said as well (%s)" % _last())
	busy.in_physics = 500
	await _pictures()
	check(watch.said.size() == 3 and _took("physics") >= 0.5 and not _last().contains("nodes"), "physics by its own name (%s)" % _last())
	busy.in_nodes = 200
	await _pictures()
	check(watch.said.size() == 3, "a short one isn't said")

	var world := FakeSteam.World.new()
	var steam := SlowSteam.new(world, 9001)
	var peer := SteamPeer.new()
	peer.steam = steam
	peer.host("test", 4)
	busy.peer = peer
	await _pictures()
	steam.ms = 600
	busy.in_nodes = 100
	await _pictures()
	check(watch.said.size() == 4 and _took("of it Steam") >= 0.6 and _took("messages") >= 0.6, "a slow Steam is counted apart (%s)" % _last())
	check(peer._stood_ms >= 600, "...and the line's own longest is kept for when it ends (%d ms)" % peer._stood_ms)
	busy.in_nodes = 500
	await _pictures()
	check(_took("Steam") < 0.0, "...and is no part of the next one (%s)" % _last())
	check(not _last().contains("just before"), "nothing was done just before")
	# messages not read, while the pictures go on: Steam's own line says that, and this one doesn't
	var lines: int = watch.said.size()
	for ms: int in [3300, 3100]:
		var before: int = peer.unread
		busy.peer = null
		var till := Time.get_ticks_msec() + ms
		while Time.get_ticks_msec() < till:
			await process_frame
		busy.peer = peer
		await _pictures()
		check(peer.unread == before + 1 and watch.said.size() == lines, "no messages read for %.1f s in a game that goes on: said by the line alone, each time" % (ms / 1000.0))
	busy.peer = null
	peer.close()
	world.accounts.clear()   # (each has the other)

	Standstill.did("graphics set to High")
	busy.in_nodes = 500
	await _pictures()
	check(_last().contains("just before: graphics set to High"), "what was done just before is said (%s)" % _last())

	var scrub := Scrub.new()
	var line := "WARNING: [still] " + _last()
	scrub.learn(line)
	check(scrub.clean("WARNING: [steam] no messages read for 3.3 s (Steam kept the line up)") != "", "...and the line of messages not read")
	check(scrub.clean(line) == line and scrub.left_out == 0, "a report shows the line as it is (%s)" % scrub.clean(line))
	game.queue_free()
	await process_frame
	await _round_start()
	print("%d failures" % failures)
	await process_frame
	quit(1 if failures > 0 else 0)


# A round that starts before all its props have been made once: the real game, whose log then names them.
func _round_start() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main.booted:
		await process_frame
	for i in 5:
		await process_frame
	watch = main.get_node("Standstill")
	watch.stood = 0.1
	watch.said.clear()
	main.start_practice()
	main.start_round()
	await _pictures()
	check(watch.said.any(func(l: String) -> bool: return l.contains("the round's props ")), "a round whose props weren't made yet: they are named (%s)" % [watch.said])
	load("res://scripts/bg_tasks.gd").finish_all()


func _pictures() -> void:
	for i in 4:
		await physics_frame
		await process_frame


# How long the last line gives a part (s; a busy PC takes longer than it was told to).
func _took(part: String) -> float:
	var m := RegEx.create_from_string(part + " ([0-9.]+) s").search(_last())
	return float(m.get_string(1)) if m != null else -1.0


func _last() -> String:
	return watch.said[-1] if not watch.said.is_empty() else ""
