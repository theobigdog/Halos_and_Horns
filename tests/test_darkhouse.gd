# The Darkhouse (darkhouse.gd, dark_blind.gd; Ted, Dec 15):
#   godot --headless -s res://tests/test_darkhouse.gd
# A map keeps its beam ("dark" / "flame"); the beam turns by the wall clock; in a practice round our own angel
# standing in its path is blinded for a moment (eased in and out, never a flash), at most once a cooldown; demons
# never are; walls block the beam and props (so disguises) never do.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const DH = preload("res://scripts/darkhouse.gd")
const DarkBlind = preload("res://scripts/dark_blind.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261215)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func blinds() -> Array:
	return main.get_children().filter(func(n): return n is CanvasLayer and n.get_script() == DarkBlind)


func clear_blinds() -> void:
	for b in blinds():
		b.free()


func _run() -> void:
	await frames(5)
	# ---- the map format ----
	var cl: Dictionary = MapData.clean({"pieces": [{"type": "building", "kind": "darkhouse", "pos": [0, 0, 0], "beam": "flame"},
			{"type": "building", "kind": "darkhouse", "pos": [60, 0, 0], "beam": "nonsense"}]})
	var ps: Array = cl["pieces"].filter(func(q): return q["type"] == "building")
	check(ps.size() == 2 and ps[0].get("beam") == "flame" and not ps[1].has("beam"), "a map keeps a darkhouse's flame beam, and drops anything else (dark is the default)")
	# ---- the clock ----
	DH.preview_time = -1.0
	var a0 := DH.angle_at(1000.0)
	check(is_equal_approx(DH.angle_at(1000.0 + DH.PERIOD), a0) and absf(DH.angle_at(1000.0 + DH.PERIOD * 0.25) - fposmod(a0 + PI * 0.5, TAU)) < 0.001,
			"the beam's angle is a function of the wall clock alone (every screen agrees, nothing sent)")
	# ---- the overlay's envelope: never a flash ----
	var worst := 0.0
	var prev := 0.0
	var peak := 0.0
	for i in 201:
		var k := DarkBlind.amount(DH.BLIND_TIME * i / 200.0, DH.BLIND_TIME)
		worst = maxf(worst, absf(k - prev) / (DH.BLIND_TIME / 200.0))
		prev = k
		peak = maxf(peak, k)
	check(DarkBlind.amount(0.0, DH.BLIND_TIME) == 0.0 and DarkBlind.amount(DH.BLIND_TIME, DH.BLIND_TIME) == 0.0 and peak > 0.99 and worst < 3.0,
			"the darkness eases in from nothing and back out to nothing (fastest change %.2f a second)" % worst)

	# ---- in a round ----
	main.load_map(MapData.clean({"pieces": [{"type": "building", "kind": "darkhouse", "pos": [0, 0, 0]}]}))
	main.start_practice()
	await frames(10)
	var player = main.player
	var beams := get_nodes_in_group("darkhouse_beam").filter(func(n): return main.world_root.is_ancestor_of(n))
	check(beams.size() == 1 and beams[0].beam_kind == "dark", "the map's darkhouse is built with its dark beam (%d)" % beams.size())
	if beams.is_empty():
		_done()
		return
	var bm = beams[0]
	check(main.role == "angel", "practice starts as an angel")
	DH.preview_time = 0.0   # (the beam points along +x)
	DH.reset_cooldown()
	clear_blinds()
	for i in 30:
		await frames(1)
		if main.state == main.State.HUNTING:
			break
	check(main.state == main.State.HUNTING, "the hunt starts")
	player.global_position = Vector3(-20, 0.1, 0)   # (behind the tower: out of the beam)
	player.velocity = Vector3.ZERO
	await frames(10)
	check(blinds().is_empty(), "an angel out of the beam sees nothing")
	player.global_position = Vector3(20, 0.1, 0)
	player.velocity = Vector3.ZERO
	await frames(3)
	var head: Vector3 = player.global_position + Vector3.UP * 1.6
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	check(bm.hits(head, space, player), "an angel's head 20 m out is in the beam's path")
	var got := blinds()
	check(got.size() == 1, "...and the angel standing there is blinded, on this screen (%d)" % got.size())
	if got.size() == 1:
		check(got[0].flame == false and is_equal_approx(got[0].life, DH.BLIND_TIME), "...by the darkness, for %.1f s" % DH.BLIND_TIME)
	await frames(20)
	check(blinds().size() <= 1, "standing in it doesn't stack blindings")
	await frames(int(DH.BLIND_TIME * 60.0) + 20)
	check(blinds().is_empty(), "the darkness lifts by itself")
	await frames(30)
	check(blinds().is_empty(), "...and not again straight away: once a cooldown (%.0f s)" % DH.COOLDOWN)
	# no longer in the beam once it has turned away
	DH.preview_time = DH.PERIOD * 0.5
	await frames(2)
	check(not bm.hits(head, space, player), "once the beam has turned away, it misses")
	DH.preview_time = 0.0
	await frames(2)
	# a wall between blocks it; a prop (or a demon disguised as one) never does
	var mid: Vector3 = (bm.global_position + head) * 0.5
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.5, 6, 6)
	cs.shape = bx
	wall.add_child(cs)
	main.world_root.add_child(wall)
	wall.global_position = mid
	await frames(2)
	check(not bm.hits(head, space, player), "a wall between the darkhouse and the angel shades them")
	wall.add_to_group("prop")
	await frames(1)
	check(bm.hits(head, space, player), "...but a prop never does (so a disguised demon can't)")
	wall.queue_free()
	await frames(2)
	# demons are never blinded
	clear_blinds()
	DH.reset_cooldown()
	main.role = "demon"
	await frames(10)
	check(blinds().is_empty(), "a demon in the beam sees nothing")
	main.role = "angel"
	await frames(3)
	check(blinds().size() == 1, "(...and an angel there again does)")
	# the flame beam
	clear_blinds()
	DH.reset_cooldown()
	DH.set_beam(bm.get_parent(), "flame")
	await frames(3)
	got = blinds()
	check(bm.beam_kind == "flame" and got.size() == 1 and got[0].flame == true, "the flame beam blinds too (its sooty darkness)")
	check(bm.get_node("BeamCone").material_override == DH.material("dk_beam_flame", 0), "...and draws as flames")
	clear_blinds()
	# the tower: walk-in, with open windows
	check(DH.open_windows(0).size() == 4, "four windows a demon can get out of")
	_done()


func _done() -> void:
	DH.preview_time = -1.0
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures else 0)
