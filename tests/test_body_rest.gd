# The looks built ahead for later (body_builder.gd `warm`) wait while a round is played, give way part way through to a
# look somebody is waiting for, and are each built only once.   (Ted's playtest logs, Dec 19)
#   godot --headless -s res://tests/test_body_rest.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const B = Bodies.BodyBuilder
const PieceCache = preload("res://scripts/piece_cache.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _wait(cond: Callable, ms: int) -> bool:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await process_frame
	return false


func _warm_left() -> int:
	B._mx.lock()
	var n: int = B._warm.size() + (1 if B._building == "(warm)" else 0)
	B._mx.unlock()
	return n


func _run() -> void:
	# (a cache folder of this test's own, emptied: every piece is built)
	PieceCache.use_shipped = false
	PieceCache.dir = "user://body_rest_test/"
	DirAccess.make_dir_recursive_absolute(PieceCache.dir)
	for f in DirAccess.get_files_at(PieceCache.dir):
		DirAccess.remove_absolute(PieceCache.dir.path_join(f))
	B.sync = false   # (headless builds on the spot otherwise)
	B.predraw_ok = false
	var sets := Characters.matching_sets("demon")
	var looks := [["demon", sets[0][1]], ["demon", sets[1][1]]]

	B.set_round(true)
	Bodies.warm(looks)
	await _wait(func(): return false, 2500)
	check(_warm_left() == 2 and B._predraw.is_empty(), "a round is on: neither look is touched")

	B.set_round(false)
	var began := await _wait(func(): return B._building == "(warm)", 3000)
	check(began, "the round is over: it starts on them")
	B.set_round(true)
	var let_go := await _wait(func(): return B._building == "", 20000)
	await _wait(func(): return false, 1000)
	var left := _warm_left()
	check(let_go and left >= 1 and B._building == "", "a round starts part way through one: it stops at the next piece (%d of 2 still to do)" % left)

	B.set_round(false)
	check(await _wait(func(): return B._predraw.size() == 2 or (_warm_left() == 0 and B._building == ""), 60000), "after the round they are finished")
	# (nothing draws them here: count them as drawn, as the menus' quiet moment would)
	for e in B._predraw.duplicate():
		B._warm_done(e[1])
		e[0].free()
	B._predraw.clear()
	B.wind_down()
	await _wait(func(): return not B.working(), 5000)
	B.stop()
	var held: int = PieceCache._scenes.size()
	var misses := PieceCache.misses
	for l in looks:
		Characters.build(l[0], l[1], Bodies.BODY_HEIGHT).free()
	check(held == 0 and PieceCache.misses == misses and PieceCache._scenes.size() > 0,
			"their pieces are on disk and not kept in memory (%d), and worn now they come from there (%d built again)" % [held, PieceCache.misses - misses])

	# Your own look in every skin is a look a skin: that many lines of the same name in the log, once.
	var skins := Characters.options("skin", "angel").size() + Characters.options("skin", "demon").size()
	print("NOTE  skins: %d angel, %d demon" % [Characters.options("skin", "angel").size(), Characters.options("skin", "demon").size()])
	var built := 0
	for r in 2:
		Bodies.warm(looks)
		await _wait(func(): return _warm_left() == 0, 3000)
		built += B._predraw.size()
	check(built == 0 and skins > 0, "asked for again: nothing is built twice")
	B.stop()
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)
