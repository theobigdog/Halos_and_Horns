# Ted's playtest notes of Dec 20, in a round hosted by this copy alone (nobody joins):
#   - a prop shrunk (or grown) in Creative keeps its size on your own screen when you become it, standing and rolling
#   - the full-set bonuses follow what is worn now, not what was worn as the round began
#   - running and flying at once burns running stamina faster (rule fly_sprint), and letting go of Shift in the air
#     isn't free running; the host's own count of it lets an honest flight through and stops an endless one
#   godot --headless -s res://tests/test_worn_and_shrunk.gd
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const SetBonuses = preload("res://scripts/set_bonuses.gd")
const GameRules = preload("res://scripts/game_rules.gd")

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261220)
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


func set_of(t: String, role: String) -> Dictionary:
	for e in Characters.matching_sets(role):
		if Characters.body_piece(str(e[1]["head"])) == t:
			return (e[1] as Dictionary).duplicate()
	return {}


# How big a look is drawn: its meshes' box, in the world.
func drawn(v: Node3D) -> Vector3:
	var box := AABB()
	var first := true
	for m in ([v] if v is MeshInstance3D else []) + v.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box.size


func _run() -> void:
	await frames(5)
	main.join_port = "7849"
	main._on_host_pressed()
	await frames(5)
	var net = main.net
	net.solo_role = "demon"
	net.hide_time = 600.0
	var p = main.player

	# ---- the bonuses follow the outfit ----
	var out: Dictionary = main.outfits.duplicate(true)
	out["demon"] = set_of("InfernalDragon", "demon")
	main.outfits = out
	net.peers[1]["outfits"] = out.duplicate(true)
	net.start_round()
	await frames(3)
	check(main.role == "demon" and SetBonuses.active == ["InfernalDragon"], "a round begun in the Dragon set: its bonus is on (%s)" % str(SetBonuses.active))
	out["demon"] = set_of("ElementalWater", "demon")
	net.send_outfits(out)
	check(SetBonuses.active == ["ElementalWater"], "changed into the Water set mid-round: that one's, and only that one's (%s)" % str(SetBonuses.active))
	main.scoreboard_panel.visible = true
	main._fill_aura_list()
	await frames(2)
	var said := func() -> String:
		return " | ".join(main._scoreboard_auras.get_children().filter(func(c): return c is Label).map(func(l): return l.text))
	check("Water" in said.call() and not "Dragon" in said.call(), "...and the roster's list says so (%s)" % said.call())
	out["demon"] = Characters.default_outfit("demon")
	net.send_outfits(out)
	await frames(2)
	check(SetBonuses.active.is_empty() and "None" in said.call(), "out of any set: no bonus, and an open roster shows it at once (%s)" % said.call())
	net._roster_for(1)
	main.scoreboard_panel.visible = false

	# ---- a shrunk prop ----
	for t in ["barrel", "crate", "skull", "gravestone"]:
		if not PropLib.TYPES.has(t):
			continue
		for k in [0.5, 1.5]:
			var form := PropLib.scaled(t, k)
			var ref := PropLib.make_visual(form)
			main.add_child(ref)
			var want := drawn(ref)
			ref.free()
			p.become_possessed(form, p.global_position + Vector3.UP * 0.2, 0.0, -1)
			p.visual_root.rotation.y = -p.rotation.y   # (square to the axes, as the one measured above)
			await frames(20)
			var got := drawn(p._prop_visual())
			check(got.distance_to(want) < 0.06 * want.length(), "%s: %.2f m tall on your own screen, as built %.2f m" % [form, got.y, want.y])
			var b: Basis = p.prop_pose().basis
			check(b.get_scale().is_equal_approx(Vector3.ONE), "...and no size in the pose sent to others (%s)" % str(b.get_scale()))
	# (a small ball rolls on its own radius: it stays on the floor)
	var small := PropLib.scaled("barrel", 0.5)
	p.become_possessed(small, p.global_position, 0.0, -1)
	await frames(10)
	p.test_input = {"dir": Vector2(0, -1)}
	var lowest := INF
	var highest := 0.0
	for i in 90:
		await frames(1)
		var v: Node3D = p._prop_visual()
		highest = maxf(highest, v.global_transform.basis.get_scale().x)
		lowest = minf(lowest, v.global_transform.basis.get_scale().x)
	p.test_input = {}
	check(absf(highest - 0.5) < 0.01 and absf(lowest - 0.5) < 0.01, "a shrunk barrel stays shrunk as it moves (x%.2f to x%.2f)" % [lowest, highest])
	p.unpossess()
	await frames(5)

	# ---- running and flying ----
	check(GameRules.standard()["fly_sprint"] == 3.0, "the rule: x3 as standard (a first guess)")
	p.loadout["demon"] = ["possess", "fly"]
	var burn := func(input: Dictionary, n: int) -> float:
		p.sprint_stamina = p.SPRINT_MAX
		p._sprint_exhausted = false
		p.hatred = 100.0
		p.test_input = input
		await frames(3)
		var from: float = p.sprint_stamina
		await frames(n)
		p.test_input = {}
		return (from - p.sprint_stamina) / (n / 60.0)
	var ground: float = await burn.call({"dir": Vector2(0, -1), "run": true}, 30)
	await frames(30)
	var air: float = await burn.call({"dir": Vector2(0, 1), "run": true, "fly": true}, 30)
	check(absf(ground - 22.0) < 1.0 and absf(air - 66.0) < 2.5, "running costs %.0f a second on the ground, %.0f while flying" % [ground, air])
	# a run-up, then up with no keys: back to flying speed
	p.sprint_stamina = p.SPRINT_MAX
	p._sprint_exhausted = false
	p.hatred = 100.0
	p.global_position = main.DEMON_SPAWN + Vector3.UP * 7.0
	var ran := PropLib.speed("") * 1.6
	p.velocity = p.move_basis() * Vector3(0, 0, -ran)
	p.test_input = {"fly": true}
	await frames(5)
	check(Vector2(p.velocity.x, p.velocity.z).length() > PropLib.speed("") * 1.1, "a run-up carries into the air at first")
	await frames(60)
	var drift := Vector2(p.velocity.x, p.velocity.z).length()
	p.test_input = {}
	check(ran > PropLib.speed("") * 1.3 and drift <= PropLib.speed("") * 1.02, "a run-up (%.1f m/s) then flying with no keys: %.1f m/s, not free running" % [ran, drift])

	# the host's count, with made-up positions 30 times a second
	var fly := func(speed: float, seconds: float, on_for: float, off_for: float) -> bool:
		var rec: Dictionary = net._new_record("Test")
		rec["role"] = "demon"
		net._reset_round_mirrors(rec)
		rec["grace_until"] = 0.0
		var ok := true
		var x := 0.0
		var t := 1000.0
		while t < 1000.0 + seconds and ok:
			t += 1.0 / 30.0
			var fast := fmod(t - 1000.0, on_for + off_for) < on_for
			x += (speed if fast else PropLib.speed("")) / 30.0
			ok = net.fly_sprint_ok(rec, Vector3(x, 8, 0), true, t)
		return ok
	var run := PropLib.speed("") * 1.6
	check(fly.call(PropLib.speed(""), 60.0, 1.0, 0.0), "the host: a minute's plain flying is fine")
	check(fly.call(run, 30.0, 1.5, 6.4), "...and running flat out for 1.5 s whenever it has come back is fine")
	check(not fly.call(run, 10.0, 1.0, 0.0), "...but not running and flying for 10 s on end")

	# ---- the host's own standstill isn't held against the others ----
	await frames(130)
	check(not net._host_stalled(), "the host running along: its checks count")
	OS.delay_msec(1300)
	check(net._host_stalled(), "it stood still for 1.3 s: what arrives in that moment isn't judged by speed")
	await process_frame
	await process_frame
	check(net._host_stalled(), "...nor just after")
	var until := Time.get_ticks_msec() + 2400
	while Time.get_ticks_msec() < until:
		await process_frame
	check(not net._host_stalled(), "...but soon it is again")

	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)
